import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';

class NearbyAmbulanceModel {
  const NearbyAmbulanceModel({
    required this.id,
    required this.registrationNumber,
    required this.vehicleType,
    required this.providerName,
    this.distanceKm,
    this.etaMinutes,
  });

  final String id;
  final String registrationNumber;
  final String vehicleType;
  final String providerName;
  final double? distanceKm;
  final int? etaMinutes;

  factory NearbyAmbulanceModel.fromJson(Map<String, dynamic> json) {
    return NearbyAmbulanceModel(
      id: (json['id'] ?? '').toString(),
      registrationNumber: (json['registration_number'] ?? '').toString(),
      vehicleType: (json['vehicle_type'] ?? 'bls').toString(),
      providerName: (json['provider_name'] ?? '').toString(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      etaMinutes: (json['eta_minutes'] as num?)?.toInt(),
    );
  }
}

class AmbulanceTripModel {
  const AmbulanceTripModel({
    required this.id,
    required this.status,
    required this.vehicleType,
    required this.pickupAddress,
    this.destinationAddress,
    this.driverName,
    this.driverPhone,
    this.registrationNumber,
    this.etaMinutes,
    this.rating,
    this.createdAt,
  });

  final String id;
  final String status;
  final String vehicleType;
  final String pickupAddress;
  final String? destinationAddress;
  final String? driverName;
  final String? driverPhone;
  final String? registrationNumber;
  final int? etaMinutes;
  final int? rating;
  final DateTime? createdAt;

  bool get isTerminal =>
      status == 'completed' ||
      status == 'cancelled' ||
      status == 'no_ambulance_found';

  factory AmbulanceTripModel.fromJson(Map<String, dynamic> json) {
    final amb = json['ambulance'];
    String? reg = json['registration_number']?.toString();
    String? dName = json['driver_name']?.toString();
    String? dPhone = json['driver_phone']?.toString();
    if (amb is Map<String, dynamic>) {
      reg ??= amb['registration_number']?.toString();
      dName ??= amb['driver_name']?.toString();
      dPhone ??= amb['driver_phone']?.toString();
    }

    return AmbulanceTripModel(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? 'requested').toString(),
      vehicleType: (json['vehicle_type'] ?? 'bls').toString(),
      pickupAddress: (json['pickup_address'] ?? '').toString(),
      destinationAddress: json['destination_address']?.toString(),
      driverName: dName,
      driverPhone: dPhone,
      registrationNumber: reg,
      etaMinutes: (json['eta_minutes'] as num?)?.toInt(),
      rating: (json['rating'] as num?)?.toInt(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class AmbulanceRepository {
  AmbulanceRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<List<NearbyAmbulanceModel>> fetchNearby({
    required double lat,
    required double lng,
    String? vehicleType,
  }) async {
    final response = await _api.get<dynamic>(
      Endpoints.ambulancesNearby,
      queryParameters: <String, dynamic>{
        'lat': lat,
        'lng': lng,
        if (vehicleType != null && vehicleType.isNotEmpty)
          'vehicle_type': vehicleType,
      },
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(NearbyAmbulanceModel.fromJson)
        .toList();
  }

  Future<AmbulanceTripModel> bookTrip({
    required double pickupLat,
    required double pickupLng,
    required String pickupAddress,
    required String vehicleType,
    String? patientName,
    String? patientNotes,
    String? destinationAddress,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.ambulanceTrips,
      data: <String, dynamic>{
        'pickup_location': <String, dynamic>{
          'lat': pickupLat,
          'lng': pickupLng,
        },
        'pickup_address': pickupAddress,
        'vehicle_type': vehicleType,
        if (patientName != null && patientName.isNotEmpty)
          'patient_name': patientName,
        if (patientNotes != null && patientNotes.isNotEmpty)
          'patient_notes': patientNotes,
        if (destinationAddress != null && destinationAddress.isNotEmpty)
          'destination_address': destinationAddress,
      },
    );
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }

  Future<AmbulanceTripModel> fetchTripDetail(String id) async {
    final response =
        await _api.get<Map<String, dynamic>>(Endpoints.ambulanceTripDetail(id));
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }

  Future<AmbulanceTripModel?> fetchActiveTrip() async {
    try {
      final response =
          await _api.get<Map<String, dynamic>>(Endpoints.activeAmbulanceTrip);
      if (response.data == null || response.data!.isEmpty) return null;
      return AmbulanceTripModel.fromJson(response.data!);
    } catch (_) {
      return null;
    }
  }

  Future<AmbulanceTripModel> cancelTrip(String id, {String reason = ''}) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.ambulanceTripCancel(id),
      data: <String, dynamic>{'reason': reason},
    );
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }

  Future<AmbulanceTripModel> rateTrip({
    required String id,
    required int rating,
    String? feedback,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.ambulanceTripRate(id),
      data: <String, dynamic>{
        'rating': rating,
        if (feedback != null && feedback.isNotEmpty) 'feedback': feedback,
      },
    );
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }
}

final ambulanceRepositoryProvider = Provider<AmbulanceRepository>((ref) {
  return AmbulanceRepository(apiClient: ref.watch(apiClientProvider));
});
