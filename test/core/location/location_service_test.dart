import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:medkerala/core/location/location_service.dart';
import 'package:medkerala/core/location/location_state.dart';

class FakeLocationGateway implements LocationGateway {
  FakeLocationGateway({
    this.serviceEnabled = true,
    this.permission = LocationPermission.whileInUse,
    this.currentPosition,
    this.currentError,
    this.lastKnownPosition,
  });

  final bool serviceEnabled;
  final LocationPermission permission;
  final Position? currentPosition;
  final Object? currentError;
  final Position? lastKnownPosition;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<Position> getCurrentPosition({required Duration timeLimit}) async {
    if (currentError != null) {
      throw currentError!;
    }
    return currentPosition!;
  }

  @override
  Future<Position?> getLastKnownPosition() async => lastKnownPosition;

  @override
  Stream<Position> getPositionStream({
    required LocationSettings locationSettings,
  }) {
    return const Stream<Position>.empty();
  }

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<LocationPermission> requestPermission() async => permission;
}

Position makePosition(double lat, double lng) {
  return Position(
    longitude: lng,
    latitude: lat,
    timestamp: DateTime.utc(2026, 12, 4),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

void main() {
  test('returns live GPS position when granted', () async {
    final service = LocationService(
      gateway: FakeLocationGateway(
        currentPosition: makePosition(11.2588, 75.7804),
      ),
    );

    final result = await service.getCurrent();
    expect(result.lat, 11.2588);
    expect(result.lng, 75.7804);
    expect(result.source, LocationSource.gps);
  });

  test('falls back to last known position on timeout', () async {
    final service = LocationService(
      gateway: FakeLocationGateway(
        currentError: TimeoutException('timed out'),
        lastKnownPosition: makePosition(9.9312, 76.2673),
      ),
    );

    final result = await service.getCurrent();
    expect(result.lat, 9.9312);
    expect(result.lng, 76.2673);
    expect(result.source, LocationSource.gps);
  });

  test('falls back to district centroid when permission denied and no lastKnown',
      () async {
    const kochiFallback = UserLocation(
      lat: 9.9816,
      lng: 76.2999,
      source: LocationSource.district,
      districtCode: 'EKM',
    );

    final service = LocationService(
      gateway: FakeLocationGateway(
        permission: LocationPermission.deniedForever,
      ),
    );

    final result = await service.getCurrent(fallbackDistrict: kochiFallback);
    expect(result, kochiFallback);
  });
}
