import 'package:flutter_test/flutter_test.dart';
import 'package:medkerala/core/storage/cache_store.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:medkerala/core/storage/storage_keys.dart';

class InMemorySecureStore implements SecureStore {
  String? _access;
  String? _refresh;

  @override
  Future<void> clearTokens() async {
    _access = null;
    _refresh = null;
  }

  @override
  Future<String?> getAccessToken() async => _access;

  @override
  Future<String?> getRefreshToken() async => _refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
  }
}

class InMemoryCacheStore implements CacheStore {
  InMemoryCacheStore({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, Map<String, dynamic>> _cache = {};
  final Map<String, DateTime> _savedAt = {};
  final Map<SettingsKey, String> _settings = {};

  @override
  Future<void> clearCache() async {
    _cache.clear();
    _savedAt.clear();
  }

  @override
  Future<void> delete(String key) async {
    _cache.remove(key);
    _savedAt.remove(key);
  }

  @override
  Future<void> deleteSetting(SettingsKey key) async {
    _settings.remove(key);
  }

  @override
  Map<String, dynamic>? get(String key, {Duration? maxAge}) {
    final value = _cache[key];
    if (value == null) {
      return null;
    }
    final ts = _savedAt[key];
    if (maxAge != null && ts != null && _clock().difference(ts) > maxAge) {
      return null;
    }
    return value;
  }

  @override
  String? getSetting(SettingsKey key) => _settings[key];

  @override
  Future<void> put(String key, Map<String, dynamic> data) async {
    _cache[key] = data;
    _savedAt[key] = _clock();
  }

  @override
  Future<void> putSetting(SettingsKey key, String value) async {
    _settings[key] = value;
  }

  @override
  DateTime? savedAt(String key) => _savedAt[key];
}

void main() {
  test('InMemorySecureStore saves and clears tokens', () async {
    final store = InMemorySecureStore();
    await store.saveTokens(accessToken: 'acc-1', refreshToken: 'ref-1');
    expect(await store.getAccessToken(), 'acc-1');
    expect(await store.getRefreshToken(), 'ref-1');

    await store.clearTokens();
    expect(await store.getAccessToken(), isNull);
    expect(await store.getRefreshToken(), isNull);
  });

  test('InMemoryCacheStore enforces maxAge TTL', () async {
    var now = DateTime.utc(2026, 12, 4, 10, 0);
    final cache = InMemoryCacheStore(clock: () => now);

    await cache.put(CacheKey.districts.key, <String, dynamic>{'count': 14});
    expect(
      cache.get(CacheKey.districts.key, maxAge: const Duration(minutes: 5)),
      <String, dynamic>{'count': 14},
    );

    now = now.add(const Duration(minutes: 10));
    expect(
      cache.get(CacheKey.districts.key, maxAge: const Duration(minutes: 5)),
      isNull,
    );
  });
}
