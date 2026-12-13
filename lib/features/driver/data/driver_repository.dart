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
    final rawDist = json['distance_km'];
    final dist = rawDist is num
        ? rawDist.toDouble()
        : (rawDist != null ? double.tryParse(rawDist.toString()) : null);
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
      distanceKm: dist,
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
    this.pendingOffers = const [],
    this.todayTripsCount = 0,
  });

  final String registrationNumber;
  final String vehicleType;
  final String status;
  final String? providerName;
  final AmbulanceTripModel? activeTrip;
  final List<DriverOfferModel> pendingOffers;
  final int todayTripsCount;

  bool get isOnline => status == 'available' || status == 'on_trip';

  factory DriverStatusModel.fromJson(Map<String, dynamic> json) {
    final amb = json['ambulance'];
    final src = amb is Map<String, dynamic> ? amb : json;
    final tripRaw = json['active_trip'];
    final offersRaw =
        (json['pending_offers'] ?? json['offers']) as List<dynamic>? ??
            const [];
    return DriverStatusModel(
      registrationNumber: (src['registration_number'] ?? '').toString(),
      vehicleType: (src['vehicle_type'] ?? 'bls').toString(),
      status: (src['status'] ?? json['status'] ?? 'offline').toString(),
      providerName: (src['provider_name'] ?? json['provider_name'])?.toString(),
      activeTrip: tripRaw is Map<String, dynamic>
          ? AmbulanceTripModel.fromJson(tripRaw)
          : null,
      pendingOffers: offersRaw
          .whereType<Map<String, dynamic>>()
          .map(DriverOfferModel.fromJson)
          .toList(),
      todayTripsCount: (json['today_trips_count'] as num?)?.toInt() ?? 0,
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

  /// Backend uses `POST /driver/status/` with `{status, location}`.
  Future<DriverStatusModel> updateStatus(
    String status, {
    double? lat,
    double? lng,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.driverStatus,
      data: <String, dynamic>{
        'status': status,
        if (lat != null && lng != null)
          'location': <String, double>{'lat': lat, 'lng': lng},
      },
    );
    return DriverStatusModel.fromJson(response.data ?? const {});
  }

  Future<void> pushLocation({
    required double lat,
    required double lng,
    int? heading,
    double? speedKmh,
  }) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.driverLocation,
      data: <String, dynamic>{
        'location': <String, dynamic>{'lat': lat, 'lng': lng},
        if (heading != null) 'heading': heading,
        if (speedKmh != null) 'speed_kmh': speedKmh,
        'recorded_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<AmbulanceTripModel> acceptOffer(String offerId) async {
    final response = await _api
        .post<Map<String, dynamic>>(Endpoints.driverOfferAccept(offerId));
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }

  /// Backend uses `POST /driver/offers/{id}/reject/`.
  Future<void> rejectOffer(String offerId) async {
    await _api.post<Map<String, dynamic>>(Endpoints.driverOfferReject(offerId));
  }

  /// Backend uses `POST /driver/trips/{id}/status/`.
  Future<AmbulanceTripModel> advanceTripStatus({
    required String tripId,
    required String status,
    String? destinationHospitalId,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.driverTripStatus(tripId),
      data: <String, dynamic>{
        'status': status,
        if (destinationHospitalId != null && destinationHospitalId.isNotEmpty)
          'destination_hospital_id': destinationHospitalId,
      },
    );
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }

  Future<AmbulanceTripModel> cancelTrip({
    required String tripId,
    String reason = '',
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.driverTripCancel(tripId),
      data: <String, dynamic>{'reason': reason},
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
