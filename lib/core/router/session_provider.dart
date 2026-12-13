import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/firebase/firebase_auth_service.dart';
import 'package:medkerala/core/firebase/firestore_service.dart';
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
    this.firebaseUid,
    this.upgradeRequiredVersion,
  });

  final bool isInitialized;
  final bool isOnboarded;
  final UserModel? user;
  final String? deviceId;
  final String? firebaseUid;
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
    String? firebaseUid,
    bool clearFirebaseUid = false,
    String? upgradeRequiredVersion,
  }) {
    return SessionState(
      isInitialized: isInitialized ?? this.isInitialized,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      user: clearUser ? null : (user ?? this.user),
      deviceId: deviceId ?? this.deviceId,
      firebaseUid:
          clearFirebaseUid ? null : (firebaseUid ?? this.firebaseUid),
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
    required FirebaseAuthService firebaseAuthService,
    required FirestoreService firestoreService,
    required String Function() localeCodeGetter,
  })  : _authRepo = authRepository,
        _secureStore = secureStore,
        _cacheStore = cacheStore,
        _apiClient = apiClient,
        _deviceIdService = deviceIdService,
        _locationService = locationService,
        _pushService = pushService,
        _firebaseAuth = firebaseAuthService,
        _firestore = firestoreService,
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
  final FirebaseAuthService _firebaseAuth;
  final FirestoreService _firestore;
  final String Function() _localeCodeGetter;
  StreamSubscription<UpgradeRequiredEvent>? _upgradeSub;
  Future<void>? _guestSyncInFlight;
  DateTime? _lastGuestFailureAt;

  static const Duration _guestRetryCooldown = Duration(seconds: 30);

  Future<void> bootstrap() async {
    final identity = await _deviceIdService.getIdentity();
    final fbUser = await _firebaseAuth.ensureAnonymousGuest();
    final token = await _secureStore.getAccessToken();

    if (token != null && token.isNotEmpty) {
      try {
        final user = await _authRepo.fetchMe();
        state = state.copyWith(
          isInitialized: true,
          isOnboarded: true,
          user: user,
          deviceId: identity.deviceId,
          firebaseUid: fbUser?.uid,
        );
        unawaited(_syncCurrentUserToFirestore(user: user, identity: identity));
        return;
      } catch (_) {
        await _secureStore.clearTokens();
      }
    }

    // First-use / guest flow: create or resume an anonymous guest user bound to
    // device_id with FCM token & location in both Firebase and backend.
    await _ensureGuest(identity: identity);
  }

  Future<void> _syncCurrentUserToFirestore({
    required UserModel user,
    required DeviceIdentity identity,
    double? lat,
    double? lng,
    String? address,
  }) async {
    if (!_firebaseAuth.isReady || !_firestore.isReady) return;
    final fbUser =
        _firebaseAuth.currentUser ?? await _firebaseAuth.ensureAnonymousGuest();
    if (fbUser == null) return;
    final fcmToken = await _pushService.getFcmToken();
    if (user.isGuest) {
      await _firestore.upsertGuestUser(
        uid: fbUser.uid,
        deviceId: identity.deviceId,
        platform: identity.platform,
        fcmToken: fcmToken,
        deviceModel: identity.deviceModel,
        preferredLanguage: _localeCodeGetter(),
        lat: lat ?? user.lastKnownLat,
        lng: lng ?? user.lastKnownLng,
        address: address,
      );
    } else {
      await _firestore.upgradeGuestToRealUser(
        uid: fbUser.uid,
        deviceId: identity.deviceId,
        platform: identity.platform,
        fullName: user.fullName,
        email: user.email ?? fbUser.email,
        phone: user.phone ?? fbUser.phoneNumber,
        photoUrl: user.avatarUrl ?? fbUser.photoURL,
        districtCode: user.districtCode,
        districtName: user.districtName,
        preferredLanguage: _localeCodeGetter(),
        fcmToken: fcmToken,
        deviceModel: identity.deviceModel,
        lat: lat ?? user.lastKnownLat,
        lng: lng ?? user.lastKnownLng,
        address: address,
      );
    }
  }

  Future<void> _ensureGuest({
    required DeviceIdentity identity,
    double? lat,
    double? lng,
    String? address,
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
      address: address,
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
    String? address,
  }) async {
    final fbUser = await _firebaseAuth.ensureAnonymousGuest();
    final loc = (lat != null && lng != null)
        ? null
        : await _locationService.getCurrent();
    if (loc != null) {
      await _cacheStore.put(CacheKey.lastLocation.key, loc.toJson());
    }
    final resolvedLat = lat ?? loc?.lat;
    final resolvedLng = lng ?? loc?.lng;
    final resolvedAddress = address ?? loc?.detailedAddress;
    final fcmToken = await _pushService.getFcmToken();

    // 1. Always create/update guest user in Cloud Firestore with deviceId & FCM token.
    if (fbUser != null) {
      await _firestore.upsertGuestUser(
        uid: fbUser.uid,
        deviceId: identity.deviceId,
        platform: identity.platform,
        fcmToken: fcmToken,
        deviceModel: identity.deviceModel,
        preferredLanguage: _localeCodeGetter(),
        lat: resolvedLat,
        lng: resolvedLng,
        address: resolvedAddress,
      );
    }

    // 2. Create/update guest user on Django backend API as well.
    try {
      final session = await _authRepo.ensureGuestSession(
        deviceId: identity.deviceId,
        firebaseUid: fbUser?.uid,
        fcmToken: fcmToken,
        platform: identity.platform,
        deviceModel: identity.deviceModel,
        lat: resolvedLat,
        lng: resolvedLng,
        preferredLanguage: _localeCodeGetter(),
      );
      _lastGuestFailureAt = null;
      state = state.copyWith(
        isInitialized: true,
        isOnboarded: true,
        user: session.user,
        deviceId: identity.deviceId,
        firebaseUid: fbUser?.uid,
      );
    } catch (err) {
      _lastGuestFailureAt = DateTime.now();
      AppLogger.w('Backend guest session init deferred (offline/network)', err);
      final fallbackUser = fbUser != null
          ? UserModel(
              id: fbUser.uid,
              fullName: 'Guest',
              role: 'citizen',
              isGuest: true,
              deviceId: identity.deviceId,
              preferredLanguage: _localeCodeGetter(),
              lastKnownLat: resolvedLat,
              lastKnownLng: resolvedLng,
            )
          : null;
      if (!state.isInitialized ||
          state.deviceId != identity.deviceId ||
          state.user != null) {
        state = state.copyWith(
          isInitialized: true,
          isOnboarded: true,
          user: fallbackUser,
          clearUser: fallbackUser == null,
          deviceId: identity.deviceId,
          firebaseUid: fbUser?.uid,
        );
      }
    }
  }

  /// Signs in with Google via Firebase Auth (upgrading the current guest
  /// account in-place when possible), exchanges the Firebase ID token with the
  /// Django backend (transferring guest devices/history), and updates Firestore.
  Future<UserModel> signInWithGoogle() async {
    final identity = await _deviceIdService.getIdentity();
    final fcmToken = await _pushService.getFcmToken();
    final outcome = await _firebaseAuth.signInWithGoogle(
      onBeforeSwitchFromGuest: () =>
          _firestore.releaseDeviceDoc(identity.deviceId),
    );
    return _completeFirebaseUpgrade(
      outcome: outcome,
      identity: identity,
      fcmToken: fcmToken,
    );
  }

  /// Signs in with Email & Password. Authenticates against Firebase Auth (when
  /// configured) and exchanges with the backend, falling back cleanly to
  /// backend password login when the user logs in with phone or legacy account.
  Future<UserModel> signInWithEmailOrPhone({
    required String identifier,
    required String password,
  }) async {
    final identity = await _deviceIdService.getIdentity();
    final fcmToken = await _pushService.getFcmToken();
    final cleanIdentifier = identifier.trim();
    final isEmail = cleanIdentifier.contains('@');

    if (isEmail && _firebaseAuth.isReady) {
      try {
        final outcome = await _firebaseAuth.signInWithEmailPassword(
          email: cleanIdentifier,
          password: password,
          onBeforeSwitchFromGuest: () =>
              _firestore.releaseDeviceDoc(identity.deviceId),
        );
        return await _completeFirebaseUpgrade(
          outcome: outcome,
          identity: identity,
          fcmToken: fcmToken,
        );
      } catch (firebaseErr) {
        AppLogger.w(
          'Firebase email sign-in fell back to backend password login',
          firebaseErr,
        );
      }
    }

    final session = await _authRepo.loginWithPassword(
      identifier: cleanIdentifier,
      password: password,
      deviceId: identity.deviceId,
    );
    final fbUid = _firebaseAuth.currentUid;
    state = state.copyWith(
      isInitialized: true,
      isOnboarded: true,
      user: session.user,
      deviceId: identity.deviceId,
      firebaseUid: fbUid,
    );
    unawaited(_syncCurrentUserToFirestore(user: session.user, identity: identity));
    if (fcmToken != null && fcmToken.isNotEmpty) {
      unawaited(_pushService.registerDeviceToken(fcmToken));
    }
    return session.user;
  }

  /// Registers a new user account and upgrades the existing guest session
  /// (preserving `device_id` and FCM tokens) across BOTH Firebase Auth +
  /// Cloud Firestore AND the Med Kerala backend.
  Future<UserModel> registerAndUpgradeGuest({
    required String fullName,
    required String phone,
    required String password,
    String? email,
    String? districtCode,
  }) async {
    final identity = await _deviceIdService.getIdentity();
    final fcmToken = await _pushService.getFcmToken();
    final cleanEmail = (email ?? '').trim();

    // 1. Upgrade anonymous Firebase guest in-place via Email/Password when email is provided.
    FirebaseAuthOutcome? fbOutcome;
    if (cleanEmail.isNotEmpty && _firebaseAuth.isReady) {
      try {
        fbOutcome = await _firebaseAuth.registerWithEmailPassword(
          email: cleanEmail,
          password: password,
          fullName: fullName,
          onBeforeSwitchFromGuest: () =>
              _firestore.releaseDeviceDoc(identity.deviceId),
        );
      } catch (err) {
        AppLogger.w('Firebase guest upgrade deferred', err);
      }
    }

    // 2. Register/upgrade on backend with `device_id` to migrate guest devices & history.
    UserModel resolvedUser;
    try {
      final session = await _authRepo.registerUser(
        fullName: fullName,
        phone: phone,
        email: cleanEmail.isNotEmpty ? cleanEmail : null,
        password: password,
        districtCode: districtCode,
        preferredLanguage: _localeCodeGetter(),
        deviceId: identity.deviceId,
      );
      resolvedUser = session.user;
    } catch (backendErr) {
      if (fbOutcome != null && fbOutcome.idToken.isNotEmpty) {
        // Fallback: exchange Firebase token if backend password registration failed.
        return _completeFirebaseUpgrade(
          outcome: fbOutcome,
          identity: identity,
          fcmToken: fcmToken,
          fullNameOverride: fullName,
          phoneOverride: phone,
        );
      }
      rethrow;
    }

    final activeFbUid = fbOutcome?.user.uid ?? _firebaseAuth.currentUid;
    state = state.copyWith(
      isInitialized: true,
      isOnboarded: true,
      user: resolvedUser,
      deviceId: identity.deviceId,
      firebaseUid: activeFbUid,
    );

    if (activeFbUid != null) {
      await _firestore.upgradeGuestToRealUser(
        uid: activeFbUid,
        deviceId: identity.deviceId,
        platform: identity.platform,
        fullName: resolvedUser.fullName.isNotEmpty
            ? resolvedUser.fullName
            : fullName,
        email: resolvedUser.email ?? cleanEmail,
        phone: resolvedUser.phone ?? phone,
        photoUrl: resolvedUser.avatarUrl ?? fbOutcome?.user.photoURL,
        districtCode: resolvedUser.districtCode ?? districtCode,
        districtName: resolvedUser.districtName,
        preferredLanguage: _localeCodeGetter(),
        fcmToken: fcmToken,
        deviceModel: identity.deviceModel,
      );
    }

    if (fcmToken != null && fcmToken.isNotEmpty) {
      unawaited(_pushService.registerDeviceToken(fcmToken));
    }
    return resolvedUser;
  }

  Future<UserModel> _completeFirebaseUpgrade({
    required FirebaseAuthOutcome outcome,
    required DeviceIdentity identity,
    required String? fcmToken,
    String? fullNameOverride,
    String? phoneOverride,
  }) async {
    final fbUser = outcome.user;
    UserModel resolvedUser;

    try {
      final session = await _authRepo.loginWithFirebaseToken(
        outcome.idToken,
        deviceId: identity.deviceId,
        fcmToken: fcmToken,
        fullName: fullNameOverride ?? fbUser.displayName,
        phone: phoneOverride ?? fbUser.phoneNumber,
        preferredLanguage: _localeCodeGetter(),
      );
      resolvedUser = session.user;
    } catch (err) {
      AppLogger.w(
        'Backend Firebase token exchange unavailable; using Firebase profile',
        err,
      );
      resolvedUser = UserModel(
        id: fbUser.uid,
        fullName: (fullNameOverride ?? fbUser.displayName ?? '').trim().isNotEmpty
            ? (fullNameOverride ?? fbUser.displayName!).trim()
            : (fbUser.email?.split('@').first ?? 'Med Kerala User'),
        role: 'citizen',
        isGuest: false,
        deviceId: identity.deviceId,
        email: fbUser.email,
        phone: phoneOverride ?? fbUser.phoneNumber,
        avatarUrl: fbUser.photoURL,
        preferredLanguage: _localeCodeGetter(),
      );
    }

    await _firestore.upgradeGuestToRealUser(
      uid: fbUser.uid,
      deviceId: identity.deviceId,
      platform: identity.platform,
      fullName: resolvedUser.fullName,
      email: resolvedUser.email ?? fbUser.email,
      phone: resolvedUser.phone ?? fbUser.phoneNumber,
      photoUrl: resolvedUser.avatarUrl ?? fbUser.photoURL,
      districtCode: resolvedUser.districtCode,
      districtName: resolvedUser.districtName,
      preferredLanguage: _localeCodeGetter(),
      fcmToken: fcmToken,
      deviceModel: identity.deviceModel,
    );

    state = state.copyWith(
      isInitialized: true,
      isOnboarded: true,
      user: resolvedUser,
      deviceId: identity.deviceId,
      firebaseUid: fbUser.uid,
    );
    if (fcmToken != null && fcmToken.isNotEmpty) {
      unawaited(_pushService.registerDeviceToken(fcmToken));
    }
    return resolvedUser;
  }

  /// Called from HomeScreen after requesting location permission and fetching GPS
  /// to persist location and FCM token on BOTH backend and Cloud Firestore.
  Future<void> syncDeviceLocationAndToken({
    required double lat,
    required double lng,
    String? address,
  }) async {
    final identity = await _deviceIdService.getIdentity();
    final fbUid = _firebaseAuth.currentUid;
    if (fbUid != null) {
      unawaited(
        _firestore.updateLocation(
          uid: fbUid,
          deviceId: identity.deviceId,
          platform: identity.platform,
          lat: lat,
          lng: lng,
          address: address,
        ),
      );
    }

    if (state.isGuest) {
      await _ensureGuest(
        identity: identity,
        lat: lat,
        lng: lng,
        address: address,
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
      firebaseUid: _firebaseAuth.currentUid ?? state.firebaseUid,
    );
  }

  Future<void> refreshProfile() async {
    final user = await _authRepo.fetchMe();
    state = state.copyWith(user: user);
    final identity = await _deviceIdService.getIdentity();
    unawaited(_syncCurrentUserToFirestore(user: user, identity: identity));
  }

  Future<void> logout() async {
    final identity = await _deviceIdService.getIdentity();
    await _firestore.releaseDeviceDoc(identity.deviceId);
    await _authRepo.logout();
    await _firebaseAuth.signOut();
    await _ensureGuest(identity: identity, force: true);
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
    firebaseAuthService: ref.watch(firebaseAuthServiceProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
    localeCodeGetter: () => ref.read(localeProvider).languageCode,
  );
  unawaited(notifier.bootstrap());
  return notifier;
});
