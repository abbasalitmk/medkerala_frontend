import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:medkerala/core/storage/storage_keys.dart';

abstract class SecureStore {
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clearTokens();
}

class FlutterSecureStore implements SecureStore {
  FlutterSecureStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> getAccessToken() {
    return _storage.read(key: SecureStorageKey.accessToken.key);
  }

  @override
  Future<String?> getRefreshToken() {
    return _storage.read(key: SecureStorageKey.refreshToken.key);
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(
        key: SecureStorageKey.accessToken.key,
        value: accessToken,
      ),
      _storage.write(
        key: SecureStorageKey.refreshToken.key,
        value: refreshToken,
      ),
    ]);
  }

  @override
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: SecureStorageKey.accessToken.key),
      _storage.delete(key: SecureStorageKey.refreshToken.key),
    ]);
  }
}

final secureStoreProvider = Provider<SecureStore>((ref) {
  return FlutterSecureStore();
});
