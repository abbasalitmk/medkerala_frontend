import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';

double? _parseNum(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString());
}

class NearbyAmbulanceModel {
  const NearbyAmbulanceModel({
    required this.id,
    required this.registrationNumber,
    required this.vehicleType,
    required this.providerName,
    this.distanceKm,
    this.etaMinutes,
    this.lat,
    this.lng,
  });

  final String id;
  final String registrationNumber;
  final String vehicleType;
  final String providerName;
  final double? distanceKm;
  final int? etaMinutes;
  final double? lat;
  final double? lng;

  factory NearbyAmbulanceModel.fromJson(Map<String, dynamic> json) {
    final loc = json['location'];
    return NearbyAmbulanceModel(
      id: (json['id'] ?? '').toString(),
      registrationNumber: (json['registration_number'] ?? '').toString(),
      vehicleType: (json['vehicle_type'] ?? 'bls').toString(),
      providerName: (json['provider_name'] ?? '').toString(),
      distanceKm: _parseNum(json['distance_km']),
      etaMinutes: (json['eta_minutes'] as num?)?.toInt(),
      lat: loc is Map<String, dynamic> ? _parseNum(loc['lat']) : null,
      lng: loc is Map<String, dynamic> ? _parseNum(loc['lng']) : null,
    );
  }
}

class AmbulanceTripModel {
  const AmbulanceTripModel({
    required this.id,
    required this.status,
    required this.vehicleType,
    required this.pickupAddress,
    this.pickupLat,
    this.pickupLng,
    this.destinationAddress,
    this.destinationHospitalName,
    this.destinationLat,
    this.destinationLng,
    this.patientName,
    this.patientPhone,
    this.patientCondition,
    this.driverName,
    this.driverPhone,
    this.providerName,
    this.registrationNumber,
    this.etaMinutes,
    this.distanceKm,
    this.dispatchRound = 1,
    this.rating,
    this.createdAt,
  });

  final String id;
  final String status;
  final String vehicleType;
  final String pickupAddress;
  final double? pickupLat;
  final double? pickupLng;
  final String? destinationAddress;
  final String? destinationHospitalName;
  final double? destinationLat;
  final double? destinationLng;
  final String? patientName;
  final String? patientPhone;
  final String? patientCondition;
  final String? driverName;
  final String? driverPhone;
  final String? providerName;
  final String? registrationNumber;
  final int? etaMinutes;
  final double? distanceKm;
  final int dispatchRound;
  final int? rating;
  final DateTime? createdAt;

  bool get isTerminal =>
      status == 'completed' ||
      status == 'cancelled' ||
      status == 'no_ambulance_found';

  bool get isSearching => status == 'requested' || status == 'searching';

  factory AmbulanceTripModel.fromJson(Map<String, dynamic> json) {
    final amb = json['ambulance'];
    String? reg = json['registration_number']?.toString();
    String? dName = json['driver_name']?.toString();
    String? dPhone = json['driver_phone']?.toString();
    String? prov = json['provider_name']?.toString();
    if (amb is Map<String, dynamic>) {
      reg ??= amb['registration_number']?.toString();
      prov ??= amb['provider_name']?.toString();
      final drv = amb['driver'];
      if (drv is Map<String, dynamic>) {
        dName ??= (drv['full_name'] ?? drv['name'])?.toString();
        dPhone ??= drv['phone']?.toString();
      }
      dName ??= amb['driver_name']?.toString();
      dPhone ??= amb['driver_phone']?.toString();
    }

    final pickupLoc = json['pickup_location'];
    final destHosp = json['destination_hospital'];
    String? destHospName;
    double? destLat;
    double? destLng;
    if (destHosp is Map<String, dynamic>) {
      destHospName = destHosp['name']?.toString();
      final hLoc = destHosp['location'];
      if (hLoc is Map<String, dynamic>) {
        destLat = _parseNum(hLoc['lat']);
        destLng = _parseNum(hLoc['lng']);
      }
    }

    int? etaMin = (json['eta_minutes'] as num?)?.toInt();
    final etaSec = (json['eta_seconds'] as num?)?.toInt();
    if (etaMin == null && etaSec != null && etaSec > 0) {
      etaMin = (etaSec / 60).ceil();
    }

    return AmbulanceTripModel(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? 'requested').toString(),
      vehicleType: (json['vehicle_type'] ?? 'bls').toString(),
      pickupAddress: (json['pickup_address'] ?? '').toString(),
      pickupLat: pickupLoc is Map<String, dynamic>
          ? _parseNum(pickupLoc['lat'])
          : null,
      pickupLng: pickupLoc is Map<String, dynamic>
          ? _parseNum(pickupLoc['lng'])
          : null,
      destinationAddress: json['destination_address']?.toString(),
      destinationHospitalName: destHospName,
      destinationLat: destLat,
      destinationLng: destLng,
      patientName: json['patient_name']?.toString(),
      patientPhone: json['patient_phone']?.toString(),
      patientCondition:
          (json['patient_condition'] ?? json['patient_notes'])?.toString(),
      driverName: dName,
      driverPhone: dPhone,
      providerName: prov,
      registrationNumber: reg,
      etaMinutes: etaMin,
      distanceKm: _parseNum(json['distance_km']),
      dispatchRound: (json['dispatch_round'] as num?)?.toInt() ?? 1,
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
        if (vehicleType != null &&
            vehicleType.isNotEmpty &&
            vehicleType != 'any')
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

  Future<List<AmbulanceTripModel>> fetchMyTrips() async {
    final response = await _api.get<dynamic>(Endpoints.ambulanceTrips);
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(AmbulanceTripModel.fromJson)
        .toList();
  }

  Future<AmbulanceTripModel> bookTrip({
    required double pickupLat,
    required double pickupLng,
    required String pickupAddress,
    required String vehicleType,
    String? patientName,
    String? patientPhone,
    String? patientCondition,
    String? destinationHospitalId,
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
        if (patientName != null && patientName.trim().isNotEmpty)
          'patient_name': patientName.trim(),
        if (patientPhone != null && patientPhone.trim().isNotEmpty)
          'patient_phone': patientPhone.trim(),
        if (patientCondition != null && patientCondition.trim().isNotEmpty)
          'patient_condition': patientCondition.trim(),
        if (destinationHospitalId != null &&
            destinationHospitalId.trim().isNotEmpty)
          'destination_hospital_id': destinationHospitalId.trim(),
        if (destinationAddress != null && destinationAddress.trim().isNotEmpty)
          'destination_address': destinationAddress.trim(),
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
          await _api.get<dynamic>(Endpoints.activeAmbulanceTrip);
      if (response.statusCode == 204 ||
          response.data == null ||
          response.data is! Map<String, dynamic> ||
          (response.data as Map<String, dynamic>).isEmpty) {
        return null;
      }
      return AmbulanceTripModel.fromJson(
        response.data as Map<String, dynamic>,
      );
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
    String? comment,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.ambulanceTripRate(id),
      data: <String, dynamic>{
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
    return AmbulanceTripModel.fromJson(response.data ?? const {});
  }
}

final ambulanceRepositoryProvider = Provider<AmbulanceRepository>((ref) {
  return AmbulanceRepository(apiClient: ref.watch(apiClientProvider));
});
