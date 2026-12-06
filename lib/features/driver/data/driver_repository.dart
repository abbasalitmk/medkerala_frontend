import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/features/ambulance/data/ambulance_repository.dart';

class DriverOfferModel {
  const DriverOfferModel({
    required this.id,
    required this.tripId,
    required this.pickupAddress,
    required this.vehicleType,
    this.distanceKm,
    this.expiresAt,
  });

  final String id;
  final String tripId;
  final String pickupAddress;
  final String vehicleType;
  final double? distanceKm;
  final DateTime? expiresAt;

  factory DriverOfferModel.fromJson(Map<String, dynamic> json) {
    final trip = json['trip'];
    return DriverOfferModel(
      id: (json['id'] ?? '').toString(),
      tripId: (json['trip_id'] ??
              (trip is Map<String, dynamic> ? trip['id'] : '') ??
              '')
          .toString(),
      pickupAddress: (json['pickup_address'] ??
              (trip is Map<String, dynamic> ? trip['pickup_address'] : '') ??
              '')
          .toString(),
      vehicleType: (json['vehicle_type'] ??
              (trip is Map<String, dynamic> ? trip['vehicle_type'] : 'bls') ??
              'bls')
          .toString(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
    );
  }
}

class DriverStatusModel {
  const DriverStatusModel({
    required this.registrationNumber,
    required this.vehicleType,
    required this.status,
    this.providerName,
    this.activeTrip,
  });

  final String registrationNumber;
  final String vehicleType;
  final String status;
  final String? providerName;
  final AmbulanceTripModel? activeTrip;

  bool get isOnline => status == 'available' || status == 'on_trip';

  factory DriverStatusModel.fromJson(Map<String, dynamic> json) {
    final tripRaw = json['active_trip'];
    return DriverStatusModel(
      registrationNumber: (json['registration_number'] ?? '').toString(),
      vehicleType: (json['vehicle_type'] ?? 'bls').toString(),
      status: (json['status'] ?? 'offline').toString(),
      providerName: json['provider_name']?.toString(),
      activeTrip: tripRaw is Map<String, dynamic>
          ? AmbulanceTripModel.fromJson(tripRaw)
          : null,
    );
  }
}

class DriverRepository {
  DriverRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<DriverStatusModel> fetchDriverProfile() async {
    final response = await _api.get<Map<String, dynamic>>(Endpoints.driverMe);
    return DriverStatusModel.fromJson(response.data ?? const {});
  }

  Future<DriverStatusModel> updateStatus(String status) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.driverStatus,
      data: <String, dynamic>{'status': status},
    );
    return DriverStatusModel.fromJson(response.data ?? const {});
  }

  Future<void> pushLocation({
    required double lat,
    required double lng,
    double? heading,
    double? speedKmh,
  }) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.driverLocation,
      data: <String, dynamic>{
        'location': <String, dynamic>{'lat': lat, 'lng': lng},
        if (heading != null) 'heading': heading,
        if (speedKmh != null) 'speed_kmh': speedKmh,
      },
    );
  }

  Future<List<DriverOfferModel>> fetchPendingOffers() async {
    final response = await _api.get<dynamic>(Endpoints.driverOffers);
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(DriverOfferModel.fromJson)
        .toList();
  }

  Future<AmbulanceTripModel> acceptOffer(String offerId) async {
    final response = await _api
        .post<Map<String, dynamic>>(Endpoints.driverOfferAccept(offerId));
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }

  Future<void> declineOffer(String offerId) async {
    await _api.post<Map<String, dynamic>>(Endpoints.driverOfferDecline(offerId));
  }

  Future<AmbulanceTripModel> advanceTripStatus({
    required String tripId,
    required String status,
  }) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.driverTripStatus(tripId),
      data: <String, dynamic>{'status': status},
    );
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }

  Future<List<AmbulanceTripModel>> fetchDriverTrips() async {
    final response = await _api.get<dynamic>(Endpoints.driverTrips);
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(AmbulanceTripModel.fromJson)
        .toList();
  }
}

final driverRepositoryProvider = Provider<DriverRepository>((ref) {
  return DriverRepository(apiClient: ref.watch(apiClientProvider));
});
