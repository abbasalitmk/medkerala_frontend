import 'dart:io' show Platform;
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/storage/cache_store.dart';
import 'package:medkerala/core/storage/storage_keys.dart';

class DeviceIdentity {
  const DeviceIdentity({
    required this.deviceId,
    required this.platform,
    required this.deviceModel,
  });

  final String deviceId;
  final String platform;
  final String deviceModel;
}

class DeviceIdService {
  DeviceIdService({required CacheStore cacheStore}) : _cacheStore = cacheStore;

  final CacheStore _cacheStore;
  DeviceIdentity? _cached;

  Future<DeviceIdentity> getIdentity() async {
    if (_cached != null) return _cached!;

    final platform = kIsWeb
        ? 'web'
        : Platform.isIOS
            ? 'ios'
            : 'android';

    String? storedId = _cacheStore.readSetting<String>(SettingsKey.deviceId);
    String model = platform;

    try {
      final plugin = DeviceInfoPlugin();
      if (!kIsWeb && Platform.isAndroid) {
        final info = await plugin.androidInfo;
        model = '${info.manufacturer} ${info.model}'.trim();
        if (storedId == null || storedId.isEmpty) {
          final hw = info.id.trim();
          if (hw.isNotEmpty) storedId = 'and-$hw';
        }
      } else if (!kIsWeb && Platform.isIOS) {
        final info = await plugin.iosInfo;
        model = info.utsname.machine.trim();
        if (storedId == null || storedId.isEmpty) {
          final vendorId = (info.identifierForVendor ?? '').trim();
          if (vendorId.isNotEmpty) storedId = 'ios-$vendorId';
        }
      }
    } catch (_) {
      // Fallback to generated persistent ID below.
    }

    if (storedId == null || storedId.isEmpty) {
      storedId = _generateRandomId(platform);
    }

    await _cacheStore.writeSetting(SettingsKey.deviceId, storedId);
    _cached = DeviceIdentity(
      deviceId: storedId,
      platform: platform,
      deviceModel: model.length > 80 ? model.substring(0, 80) : model,
    );
    return _cached!;
  }

  static String _generateRandomId(String prefix) {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '$prefix-$hex';
  }
}

final deviceIdServiceProvider = Provider<DeviceIdService>((ref) {
  return DeviceIdService(cacheStore: ref.watch(cacheStoreProvider));
});
