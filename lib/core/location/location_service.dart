import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/utils/app_logger.dart';

abstract class LocationGateway {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition({required Duration timeLimit});
  Future<Position?> getLastKnownPosition();
  Stream<Position> getPositionStream({
    required LocationSettings locationSettings,
  });
  Future<bool> openAppSettings();
}

class GeolocatorGateway implements LocationGateway {
  const GeolocatorGateway();

  @override
  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  @override
  Future<LocationPermission> checkPermission() {
    return Geolocator.checkPermission();
  }

  @override
  Future<LocationPermission> requestPermission() {
    return Geolocator.requestPermission();
  }

  @override
  Future<Position> getCurrentPosition({required Duration timeLimit}) {
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: timeLimit,
      ),
    );
  }

  @override
  Future<Position?> getLastKnownPosition() {
    return Geolocator.getLastKnownPosition();
  }

  @override
  Stream<Position> getPositionStream({
    required LocationSettings locationSettings,
  }) {
    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

enum AppLocationPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  serviceDisabled,
}

class LocationService {
  LocationService({LocationGateway? gateway})
      : _gateway = gateway ?? const GeolocatorGateway();

  final LocationGateway _gateway;
  Future<AppLocationPermissionStatus>? _pendingPermission;

  Future<AppLocationPermissionStatus> ensurePermission() {
    final inFlight = _pendingPermission;
    if (inFlight != null) return inFlight;

    final future = _requestPermissionInternal();
    _pendingPermission = future;
    future.whenComplete(() {
      if (identical(_pendingPermission, future)) {
        _pendingPermission = null;
      }
    });
    return future;
  }

  Future<AppLocationPermissionStatus> _requestPermissionInternal() async {
    final serviceEnabled = await _gateway.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return AppLocationPermissionStatus.serviceDisabled;
    }

    var permission = await _gateway.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await _gateway.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      return AppLocationPermissionStatus.permanentlyDenied;
    }
    if (permission == LocationPermission.denied) {
      return AppLocationPermissionStatus.denied;
    }
    return AppLocationPermissionStatus.granted;
  }

  Future<UserLocation> getCurrent({UserLocation? fallbackDistrict}) async {
    final fallback = fallbackDistrict ?? UserLocation.keralaDefault;

    try {
      final status = await ensurePermission();
      if (status != AppLocationPermissionStatus.granted) {
        return _tryLastKnownOrFallback(fallback);
      }

      final position = await _gateway.getCurrentPosition(
        timeLimit: const Duration(seconds: 10),
      );
      return UserLocation(
        lat: position.latitude,
        lng: position.longitude,
        source: LocationSource.gps,
      );
    } catch (error, stackTrace) {
      AppLogger.w(
        'Failed to get live GPS position; trying fallback chain',
        error,
        stackTrace,
      );
      return _tryLastKnownOrFallback(fallback);
    }
  }

  Future<UserLocation> _tryLastKnownOrFallback(UserLocation fallback) async {
    try {
      final lastKnown = await _gateway.getLastKnownPosition();
      if (lastKnown != null) {
        return UserLocation(
          lat: lastKnown.latitude,
          lng: lastKnown.longitude,
          source: LocationSource.gps,
        );
      }
    } catch (error, stackTrace) {
      AppLogger.w('Failed to read last known position', error, stackTrace);
    }
    return fallback;
  }

  Stream<Position> positionStream({int distanceFilterMeters = 10}) {
    return _gateway.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: distanceFilterMeters,
      ),
    );
  }

  Future<bool> openSettings() => _gateway.openAppSettings();
}
