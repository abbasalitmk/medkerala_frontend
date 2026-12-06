import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/storage/cache_store.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:medkerala/core/storage/storage_keys.dart';
import 'package:medkerala/features/auth/data/auth_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';

class SessionState {
  const SessionState({
    this.isInitialized = false,
    this.isOnboarded = false,
    this.user,
    this.upgradeRequiredVersion,
  });

  final bool isInitialized;
  final bool isOnboarded;
  final UserModel? user;
  final String? upgradeRequiredVersion;

  bool get isAuthenticated => user != null;
  bool get isDriver => user?.isDriver ?? false;
  bool get needsProfileSetup => user?.needsProfileSetup ?? false;
  bool get requiresUpgrade => upgradeRequiredVersion != null;

  SessionState copyWith({
    bool? isInitialized,
    bool? isOnboarded,
    UserModel? user,
    bool clearUser = false,
    String? upgradeRequiredVersion,
  }) {
    return SessionState(
      isInitialized: isInitialized ?? this.isInitialized,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      user: clearUser ? null : (user ?? this.user),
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
  })  : _authRepo = authRepository,
        _secureStore = secureStore,
        _cacheStore = cacheStore,
        super(const SessionState()) {
    _upgradeSub = apiClient.upgradeRequiredStream.listen((event) {
      state = state.copyWith(
        upgradeRequiredVersion: event.minSupportedVersion ?? 'latest',
      );
    });
  }

  final AuthRepository _authRepo;
  final SecureStore _secureStore;
  final CacheStore _cacheStore;
  StreamSubscription<UpgradeRequiredEvent>? _upgradeSub;

  Future<void> bootstrap() async {
    final onboarded =
        _cacheStore.readSetting<bool>(SettingsKey.onboarded) ?? false;
    final token = await _secureStore.getAccessToken();
    if (token == null || token.isEmpty) {
      state = state.copyWith(
        isInitialized: true,
        isOnboarded: onboarded,
        clearUser: true,
      );
      return;
    }

    try {
      final user = await _authRepo.fetchMe();
      state = state.copyWith(
        isInitialized: true,
        isOnboarded: true,
        user: user,
      );
    } catch (_) {
      await _secureStore.clearTokens();
      state = state.copyWith(
        isInitialized: true,
        isOnboarded: onboarded,
        clearUser: true,
      );
    }
  }

  Future<void> completeOnboarding() async {
    await _cacheStore.writeSetting(SettingsKey.onboarded, true);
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
    state = state.copyWith(clearUser: true);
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
  );
  unawaited(notifier.bootstrap());
  return notifier;
});
