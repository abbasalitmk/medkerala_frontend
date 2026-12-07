import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/location/location_service.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/storage/cache_store.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:medkerala/core/storage/storage_keys.dart';
import 'package:medkerala/core/utils/app_logger.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

class CurrentLocationNotifier extends AsyncNotifier<UserLocation> {
  static const Duration syncThrottle = Duration(minutes: 15);
  DateTime? _lastSyncedAt;

  UserLocation? _readCachedLocation() {
    try {
      final raw = ref.read(cacheStoreProvider).get(CacheKey.lastLocation.key);
      if (raw != null) {
        return UserLocation.fromJson(raw);
      }
    } catch (error, stackTrace) {
      AppLogger.w('Failed to read cached location', error, stackTrace);
    }
    return null;
  }

  Future<void> _persistCachedLocation(UserLocation location) async {
    try {
      await ref
          .read(cacheStoreProvider)
          .put(CacheKey.lastLocation.key, location.toJson());
    } catch (error, stackTrace) {
      AppLogger.w('Failed to store location locally', error, stackTrace);
    }
  }

  @override
  Future<UserLocation> build() async {
    final cached = _readCachedLocation();
    final location = await ref
        .read(locationServiceProvider)
        .getCurrent(fallbackDistrict: cached);
    await _persistCachedLocation(location);
    unawaited(_syncToBackendIfNeeded(location));
    return location;
  }

  Future<UserLocation> refresh({UserLocation? fallbackDistrict}) async {
    final cached = fallbackDistrict ?? _readCachedLocation();
    final location = await ref
        .read(locationServiceProvider)
        .getCurrent(fallbackDistrict: cached);
    await _persistCachedLocation(location);
    state = AsyncValue.data(location);
    unawaited(_syncToBackendIfNeeded(location, force: true));
    return location;
  }

  Future<void> setManualLocation({
    required double lat,
    required double lng,
    required String address,
    String? districtCode,
  }) async {
    final updated = UserLocation(
      lat: lat,
      lng: lng,
      source: LocationSource.manual,
      address: address,
      districtCode: districtCode,
    );
    await _persistCachedLocation(updated);
    state = AsyncValue.data(updated);
    await _syncToBackendIfNeeded(updated, force: true);
  }

  Future<void> _syncToBackendIfNeeded(
    UserLocation location, {
    bool force = false,
  }) async {
    final now = DateTime.now().toUtc();
    if (!force &&
        _lastSyncedAt != null &&
        now.difference(_lastSyncedAt!) < syncThrottle) {
      return;
    }

    final token = await ref.read(secureStoreProvider).getAccessToken();
    if (token == null || token.isEmpty) {
      return;
    }

    try {
      await ref.read(apiClientProvider).patch<void>(
            Endpoints.meLocation,
            data: location.toApiLocationBody(),
          );
      _lastSyncedAt = now;
    } catch (error, stackTrace) {
      AppLogger.w('Failed to sync location to backend', error, stackTrace);
    }
  }
}

final currentLocationProvider =
    AsyncNotifierProvider<CurrentLocationNotifier, UserLocation>(
  CurrentLocationNotifier.new,
);
