import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:medkerala/core/storage/storage_keys.dart';

abstract class CacheStore {
  Future<void> put(String key, Map<String, dynamic> data);
  Map<String, dynamic>? get(String key, {Duration? maxAge});
  DateTime? savedAt(String key);
  Future<void> delete(String key);
  Future<void> clearCache();

  String? getSetting(SettingsKey key);
  Future<void> putSetting(SettingsKey key, String value);
  Future<void> deleteSetting(SettingsKey key);
  T? readSetting<T>(SettingsKey key);
  Future<void> writeSetting<T>(SettingsKey key, T value);
}

class HiveCacheStore implements CacheStore {
  HiveCacheStore({
    Box<String>? cacheBox,
    Box<String>? settingsBox,
    DateTime Function()? clock,
  })  : _cacheBoxOverride = cacheBox,
        _settingsBoxOverride = settingsBox,
        _clock = clock ?? DateTime.now;

  final Box<String>? _cacheBoxOverride;
  final Box<String>? _settingsBoxOverride;
  final DateTime Function() _clock;

  Box<String> get _cacheBox =>
      _cacheBoxOverride ?? Hive.box<String>(StorageBox.cache.boxName);

  Box<String> get _settingsBox =>
      _settingsBoxOverride ?? Hive.box<String>(StorageBox.settings.boxName);

  @override
  Future<void> put(String key, Map<String, dynamic> data) async {
    final envelope = <String, dynamic>{
      'saved_at': _clock().toUtc().toIso8601String(),
      'data': data,
    };
    await _cacheBox.put(key, jsonEncode(envelope));
  }

  @override
  Map<String, dynamic>? get(String key, {Duration? maxAge}) {
    final raw = _cacheBox.get(key);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final savedAtRaw = decoded['saved_at'] as String?;
      if (maxAge != null && savedAtRaw != null) {
        final timestamp = DateTime.parse(savedAtRaw).toUtc();
        if (_clock().toUtc().difference(timestamp) > maxAge) {
          return null;
        }
      }
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        return data;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  DateTime? savedAt(String key) {
    final raw = _cacheBox.get(key);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final savedAtRaw = decoded['saved_at'] as String?;
      return savedAtRaw == null ? null : DateTime.parse(savedAtRaw).toUtc();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(String key) => _cacheBox.delete(key);

  @override
  Future<void> clearCache() => _cacheBox.clear();

  @override
  String? getSetting(SettingsKey key) => _settingsBox.get(key.key);

  @override
  Future<void> putSetting(SettingsKey key, String value) {
    return _settingsBox.put(key.key, value);
  }

  @override
  Future<void> deleteSetting(SettingsKey key) {
    return _settingsBox.delete(key.key);
  }

  @override
  T? readSetting<T>(SettingsKey key) {
    final value = getSetting(key);
    if (value == null) {
      return null;
    }
    if (T == bool) {
      return (value == 'true') as T;
    }
    if (T == int) {
      return int.tryParse(value) as T?;
    }
    if (T == double) {
      return double.tryParse(value) as T?;
    }
    return value as T?;
  }

  @override
  Future<void> writeSetting<T>(SettingsKey key, T value) {
    return putSetting(key, value.toString());
  }
}

final cacheStoreProvider = Provider<CacheStore>((ref) {
  return HiveCacheStore();
});
