import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/l10n/locale_provider.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_service.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/push/push_service.dart';
import 'package:medkerala/core/storage/cache_store.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:medkerala/core/storage/storage_keys.dart';
import 'package:medkerala/core/utils/app_logger.dart';
import 'package:medkerala/core/utils/device_id_service.dart';
import 'package:medkerala/features/auth/data/auth_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';

class SessionState {
  const SessionState({
    this.isInitialized = false,
    this.isOnboarded = true,
    this.user,
    this.deviceId,
    this.upgradeRequiredVersion,
  });

  final bool isInitialized;
  final bool isOnboarded;
  final UserModel? user;
  final String? deviceId;
  final String? upgradeRequiredVersion;

  bool get isAuthenticated => user != null;
  bool get isGuest => user == null || user!.isGuest;
  bool get isSignedInUser => user != null && !user!.isGuest;
  bool get isDriver => user?.isDriver ?? false;
  bool get needsProfileSetup =>
      isSignedInUser && (user?.needsProfileSetup ?? false);
  bool get requiresUpgrade => upgradeRequiredVersion != null;

  SessionState copyWith({
    bool? isInitialized,
    bool? isOnboarded,
    UserModel? user,
    bool clearUser = false,
    String? deviceId,
    String? upgradeRequiredVersion,
  }) {
    return SessionState(
      isInitialized: isInitialized ?? this.isInitialized,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      user: clearUser ? null : (user ?? this.user),
      deviceId: deviceId ?? this.deviceId,
      upgradeRequiredVersion:
          upgradeRequiredVersion ?? this.upgradeRequiredVersion,
    );
  }
}

class SessionNotifier extends StateNotifier<SessionState> {
  SessionNotifier({
    required AuthRepository authRepository,
    required SecureStore secureStore,
    required CacheStore cacheStore,
    required ApiClient apiClient,
    required DeviceIdService deviceIdService,
    required LocationService locationService,
    required PushService pushService,
    required String Function() localeCodeGetter,
  })  : _authRepo = authRepository,
        _secureStore = secureStore,
        _cacheStore = cacheStore,
        _apiClient = apiClient,
        _deviceIdService = deviceIdService,
        _locationService = locationService,
        _pushService = pushService,
        _localeCodeGetter = localeCodeGetter,
        super(const SessionState()) {
    _upgradeSub = _apiClient.upgradeRequiredStream.listen((event) {
      state = state.copyWith(
        upgradeRequiredVersion: event.minSupportedVersion ?? 'latest',
      );
    });
  }

  final AuthRepository _authRepo;
  final SecureStore _secureStore;
  final CacheStore _cacheStore;
  final ApiClient _apiClient;
  final DeviceIdService _deviceIdService;
  final LocationService _locationService;
  final PushService _pushService;
  final String Function() _localeCodeGetter;
  StreamSubscription<UpgradeRequiredEvent>? _upgradeSub;
  Future<void>? _guestSyncInFlight;
  DateTime? _lastGuestFailureAt;

  static const Duration _guestRetryCooldown = Duration(seconds: 30);

  Future<void> bootstrap() async {
    final identity = await _deviceIdService.getIdentity();
    final token = await _secureStore.getAccessToken();

    if (token != null && token.isNotEmpty) {
      try {
        final user = await _authRepo.fetchMe();
        state = state.copyWith(
          isInitialized: true,
          isOnboarded: true,
          user: user,
          deviceId: identity.deviceId,
        );
        return;
      } catch (_) {
        await _secureStore.clearTokens();
      }
    }

    // Optional authentication: automatically create/resume a device-based guest user
    // with current location and FCM token so all browsing/SOS features work immediately.
    await _ensureGuest(identity: identity);
  }

  Future<void> _ensureGuest({
    required DeviceIdentity identity,
    double? lat,
    double? lng,
    bool force = false,
  }) async {
    if (_guestSyncInFlight != null) {
      return _guestSyncInFlight;
    }
    final lastFail = _lastGuestFailureAt;
    if (!force &&
        lastFail != null &&
        DateTime.now().difference(lastFail) < _guestRetryCooldown) {
      return;
    }

    final future = _ensureGuestInternal(
      identity: identity,
      lat: lat,
      lng: lng,
    );
    _guestSyncInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_guestSyncInFlight, future)) {
        _guestSyncInFlight = null;
      }
    }
  }

  Future<void> _ensureGuestInternal({
    required DeviceIdentity identity,
    double? lat,
    double? lng,
  }) async {
    try {
      final loc = (lat != null && lng != null)
          ? null
          : await _locationService.getCurrent();
      if (loc != null) {
        await _cacheStore.put(CacheKey.lastLocation.key, loc.toJson());
      }
      final fcmToken = await _pushService.getFcmToken();
      final session = await _authRepo.ensureGuestSession(
        deviceId: identity.deviceId,
        fcmToken: fcmToken,
        platform: identity.platform,
        deviceModel: identity.deviceModel,
        lat: lat ?? loc?.lat,
        lng: lng ?? loc?.lng,
        preferredLanguage: _localeCodeGetter(),
      );
      _lastGuestFailureAt = null;
      state = state.copyWith(
        isInitialized: true,
        isOnboarded: true,
        user: session.user,
        deviceId: identity.deviceId,
      );
    } catch (err) {
      _lastGuestFailureAt = DateTime.now();
      AppLogger.w('Guest session init deferred (offline/network)', err);
      if (!state.isInitialized ||
          state.deviceId != identity.deviceId ||
          state.user != null) {
        state = state.copyWith(
          isInitialized: true,
          isOnboarded: true,
          deviceId: identity.deviceId,
          clearUser: true,
        );
      }
    }
  }

  /// Called from HomeScreen after requesting location permission and fetching GPS
  /// to persist location and FCM token on the backend for both guest and signed-in users.
  Future<void> syncDeviceLocationAndToken({
    required double lat,
    required double lng,
  }) async {
    final identity = await _deviceIdService.getIdentity();
    if (state.isGuest) {
      await _ensureGuest(
        identity: identity,
        lat: lat,
        lng: lng,
      );
      return;
    }

    try {
      await _apiClient.patch<void>(
        Endpoints.meLocation,
        data: <String, dynamic>{
          'location': <String, double>{'lat': lat, 'lng': lng},
        },
      );
    } catch (err) {
      AppLogger.w('Failed to persist signed-in user location', err);
    }

    final fcmToken = await _pushService.getFcmToken();
    if (fcmToken != null && fcmToken.isNotEmpty) {
      await _pushService.registerDeviceToken(fcmToken);
    }
  }

  Future<void> completeOnboarding() async {
    await _cacheStore.putSetting(SettingsKey.onboarded, 'true');
    state = state.copyWith(isOnboarded: true);
  }

  void setAuthenticatedUser(UserModel user) {
    state = state.copyWith(
      isInitialized: true,
      isOnboarded: true,
      user: user,
    );
  }

  Future<void> refreshProfile() async {
    final user = await _authRepo.fetchMe();
    state = state.copyWith(user: user);
  }

  Future<void> logout() async {
    await _authRepo.logout();
    final identity = await _deviceIdService.getIdentity();
    await _ensureGuest(identity: identity);
  }

  @override
  void dispose() {
    unawaited(_upgradeSub?.cancel());
    super.dispose();
  }
}

final sessionProvider =
    StateNotifierProvider<SessionNotifier, SessionState>((ref) {
  final notifier = SessionNotifier(
    authRepository: ref.watch(authRepositoryProvider),
    secureStore: ref.watch(secureStoreProvider),
    cacheStore: ref.watch(cacheStoreProvider),
    apiClient: ref.watch(apiClientProvider),
    deviceIdService: ref.watch(deviceIdServiceProvider),
    locationService: ref.watch(locationServiceProvider),
    pushService: ref.watch(pushServiceProvider),
    localeCodeGetter: () => ref.read(localeProvider).languageCode,
  );
  unawaited(notifier.bootstrap());
  return notifier;
});
