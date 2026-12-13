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

/// Incremented each time the user visits or returns to the Home tab so Home
/// automatically refreshes detailed GPS location and distance-sorted data.
final homeTabVisitTickProvider = StateProvider<int>((ref) => 0);

class CurrentLocationNotifier extends AsyncNotifier<UserLocation> {
  static const Duration syncThrottle = Duration(minutes: 15);
  DateTime? _lastSyncedAt;
  Future<UserLocation>? _refreshInFlight;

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

  Future<UserLocation> _enrichWithReverseGeocode(UserLocation raw) async {
    try {
      final response = await ref.read(apiClientProvider).get<Map<String, dynamic>>(
        Endpoints.reverseGeocode,
        queryParameters: <String, dynamic>{
          'lat': raw.lat,
          'lng': raw.lng,
        },
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        return raw.copyWith(updatedAt: DateTime.now());
      }
      final dist = data['district'];
      String? dCode = raw.districtCode;
      String? dName = raw.districtName;
      if (dist is Map<String, dynamic>) {
        dCode = dist['code']?.toString() ?? dCode;
        dName = (dist['name_en'] ?? dist['name'])?.toString() ?? dName;
      }
      final address = (data['address'] ?? raw.address).toString().trim();
      final shortAddress =
          (data['short_address'] ?? raw.shortAddress).toString().trim();
      return raw.copyWith(
        address: address.isNotEmpty ? address : raw.address,
        shortAddress: shortAddress.isNotEmpty ? shortAddress : raw.shortAddress,
        road: (data['road'] ?? raw.road).toString().trim(),
        sublocality: (data['sublocality'] ?? raw.sublocality).toString().trim(),
        locality: (data['locality'] ?? raw.locality).toString().trim(),
        pincode: (data['pincode'] ?? raw.pincode).toString().trim(),
        districtCode: dCode,
        districtName: dName,
        updatedAt: DateTime.now(),
      );
    } catch (error, stackTrace) {
      AppLogger.w('Reverse geocode skipped/failed', error, stackTrace);
      return raw.copyWith(updatedAt: DateTime.now());
    }
  }

  @override
  Future<UserLocation> build() async {
    final cached = _readCachedLocation();
    final raw = await ref
        .read(locationServiceProvider)
        .getCurrent(fallbackDistrict: cached);
    final enriched = await _enrichWithReverseGeocode(raw);
    await _persistCachedLocation(enriched);
    unawaited(_syncToBackendIfNeeded(enriched));
    return enriched;
  }

  Future<UserLocation> refresh({UserLocation? fallbackDistrict}) {
    final existing = _refreshInFlight;
    if (existing != null) return existing;

    final future = _refreshInternal(fallbackDistrict: fallbackDistrict);
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    return future;
  }

  Future<UserLocation> _refreshInternal({
    UserLocation? fallbackDistrict,
  }) async {
    final cached = fallbackDistrict ?? _readCachedLocation();
    final raw = await ref
        .read(locationServiceProvider)
        .getCurrent(fallbackDistrict: cached);
    final enriched = await _enrichWithReverseGeocode(raw);
    await _persistCachedLocation(enriched);
    state = AsyncValue.data(enriched);
    unawaited(_syncToBackendIfNeeded(enriched, force: true));
    return enriched;
  }

  Future<void> setManualLocation({
    required double lat,
    required double lng,
    required String address,
    String? districtCode,
    String? districtName,
  }) async {
    final base = UserLocation(
      lat: lat,
      lng: lng,
      source: LocationSource.manual,
      address: address,
      shortAddress: districtName ?? address,
      locality: districtName ?? '',
      districtCode: districtCode,
      districtName: districtName,
      updatedAt: DateTime.now(),
    );
    await _persistCachedLocation(base);
    state = AsyncValue.data(base);

    final enriched = await _enrichWithReverseGeocode(base);
    await _persistCachedLocation(enriched);
    state = AsyncValue.data(enriched);
    await _syncToBackendIfNeeded(enriched, force: true);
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
