import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/location/location_service.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:medkerala/core/utils/app_logger.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

class CurrentLocationNotifier extends AsyncNotifier<UserLocation> {
  static const Duration syncThrottle = Duration(minutes: 15);
  DateTime? _lastSyncedAt;

  @override
  Future<UserLocation> build() async {
    final location = await ref.read(locationServiceProvider).getCurrent();
    unawaited(_syncToBackendIfNeeded(location));
    return location;
  }

  Future<UserLocation> refresh({UserLocation? fallbackDistrict}) async {
    state = const AsyncValue.loading();
    final location = await ref
        .read(locationServiceProvider)
        .getCurrent(fallbackDistrict: fallbackDistrict);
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
