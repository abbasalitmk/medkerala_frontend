import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';

const List<String> kBloodGroups = [
  'O+',
  'O-',
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
];

class DonorProfileModel {
  const DonorProfileModel({
    required this.id,
    required this.bloodGroup,
    required this.isAvailable,
    required this.isVerified,
    this.weightKg,
    this.totalDonations = 0,
    this.lastDonationDate,
    this.districtName,
    this.displayName,
    this.distanceKm,
  });

  final String id;
  final String bloodGroup;
  final bool isAvailable;
  final bool isVerified;
  final double? weightKg;
  final int totalDonations;
  final String? lastDonationDate;
  final String? districtName;
  final String? displayName;
  final double? distanceKm;

  factory DonorProfileModel.fromJson(Map<String, dynamic> json) {
    return DonorProfileModel(
      id: (json['id'] ?? '').toString(),
      bloodGroup: (json['blood_group'] ?? '').toString(),
      isAvailable: json['is_available'] == true,
      isVerified: json['is_verified'] == true,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      totalDonations: (json['total_donations'] as num?)?.toInt() ?? 0,
      lastDonationDate: json['last_donation_date']?.toString(),
      districtName: json['district_name']?.toString(),
      displayName: (json['donor_name'] ?? json['first_name'])?.toString(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
    );
  }
}

class BloodRequestModel {
  const BloodRequestModel({
    required this.id,
    required this.bloodGroup,
    required this.unitsNeeded,
    required this.unitsFulfilled,
    required this.urgency,
    required this.status,
    required this.patientName,
    required this.hospitalName,
    this.contactPhone,
    this.notes,
    this.distanceKm,
    this.createdAt,
  });

  final String id;
  final String bloodGroup;
  final int unitsNeeded;
  final int unitsFulfilled;
  final String urgency;
  final String status;
  final String patientName;
  final String hospitalName;
  final String? contactPhone;
  final String? notes;
  final double? distanceKm;
  final DateTime? createdAt;

  factory BloodRequestModel.fromJson(Map<String, dynamic> json) {
    return BloodRequestModel(
      id: (json['id'] ?? '').toString(),
      bloodGroup: (json['blood_group'] ?? '').toString(),
      unitsNeeded: (json['units_needed'] as num?)?.toInt() ?? 1,
      unitsFulfilled: (json['units_fulfilled'] as num?)?.toInt() ?? 0,
      urgency: (json['urgency'] ?? 'urgent').toString(),
      status: (json['status'] ?? 'open').toString(),
      patientName: (json['patient_name'] ?? '').toString(),
      hospitalName: (json['hospital_name'] ?? '').toString(),
      contactPhone: json['contact_phone']?.toString(),
      notes: json['notes']?.toString(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class DonorResponseModel {
  const DonorResponseModel({
    required this.id,
    required this.status,
    required this.donorName,
    required this.bloodGroup,
    this.donorPhone,
    this.etaMinutes,
  });

  final String id;
  final String status;
  final String donorName;
  final String bloodGroup;
  final String? donorPhone;
  final int? etaMinutes;

  factory DonorResponseModel.fromJson(Map<String, dynamic> json) {
    return DonorResponseModel(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      donorName: (json['donor_name'] ?? 'Donor').toString(),
      bloodGroup: (json['blood_group'] ?? '').toString(),
      donorPhone: json['donor_phone']?.toString(),
      etaMinutes: (json['eta_minutes'] as num?)?.toInt(),
    );
  }
}

class BloodRepository {
  BloodRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<DonorProfileModel?> fetchMyDonorProfile() async {
    try {
      final response =
          await _api.get<Map<String, dynamic>>(Endpoints.donorMe);
      return DonorProfileModel.fromJson(response.data ?? const {});
    } catch (_) {
      return null;
    }
  }

  Future<DonorProfileModel> registerOrUpdateDonor({
    required String bloodGroup,
    required double weightKg,
    required bool isAvailable,
    String? lastDonationDate,
  }) async {
    final payload = <String, dynamic>{
      'blood_group': bloodGroup,
      'weight_kg': weightKg,
      'is_available': isAvailable,
      if (lastDonationDate != null && lastDonationDate.isNotEmpty)
        'last_donation_date': lastDonationDate,
    };
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.donorMe,
      data: payload,
    );
    return DonorProfileModel.fromJson(response.data ?? const {});
  }

  Future<DonorProfileModel> setAvailability(bool isAvailable) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.donorMeAvailability,
      data: <String, dynamic>{'is_available': isAvailable},
    );
    return DonorProfileModel.fromJson(response.data ?? const {});
  }

  Future<List<DonorProfileModel>> searchDonors({
    required String bloodGroup,
    required double lat,
    required double lng,
    double radiusKm = 25,
  }) async {
    final response = await _api.get<dynamic>(
      Endpoints.donorsSearch,
      queryParameters: <String, dynamic>{
        'blood_group': bloodGroup,
        'lat': lat,
        'lng': lng,
        'radius_km': radiusKm,
      },
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(DonorProfileModel.fromJson)
        .toList();
  }

  Future<List<BloodRequestModel>> fetchNearbyRequests({
    required double lat,
    required double lng,
  }) async {
    final response = await _api.get<dynamic>(
      Endpoints.nearbyBloodRequests,
      queryParameters: <String, dynamic>{'lat': lat, 'lng': lng},
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(BloodRequestModel.fromJson)
        .toList();
  }

  Future<List<BloodRequestModel>> fetchMyRequests() async {
    final response = await _api.get<dynamic>(
      Endpoints.bloodRequests,
      queryParameters: const <String, dynamic>{'mine': true},
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(BloodRequestModel.fromJson)
        .toList();
  }

  Future<BloodRequestModel> createBloodRequest({
    required String bloodGroup,
    required int unitsNeeded,
    required String urgency,
    required String patientName,
    required String hospitalName,
    required String contactPhone,
    required double lat,
    required double lng,
    String? notes,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequests,
      data: <String, dynamic>{
        'blood_group': bloodGroup,
        'units_needed': unitsNeeded,
        'urgency': urgency,
        'patient_name': patientName,
        'hospital_name': hospitalName,
        'contact_phone': contactPhone,
        'location': <String, dynamic>{'lat': lat, 'lng': lng},
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    return BloodRequestModel.fromJson(response.data ?? const {});
  }

  Future<BloodRequestModel> fetchRequestDetail(String id) async {
    final response =
        await _api.get<Map<String, dynamic>>(Endpoints.bloodRequestDetail(id));
    return BloodRequestModel.fromJson(response.data ?? const {});
  }

  Future<List<DonorResponseModel>> fetchRequestResponses(String id) async {
    final response =
        await _api.get<dynamic>(Endpoints.bloodRequestResponses(id));
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(DonorResponseModel.fromJson)
        .toList();
  }

  Future<void> respondToRequest({
    required String requestId,
    required String status,
  }) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequestRespond(requestId),
      data: <String, dynamic>{'status': status},
    );
  }

  Future<void> fulfilRequest(String requestId) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequestFulfil(requestId),
    );
  }

  Future<void> cancelRequest(String requestId) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequestCancel(requestId),
    );
  }
}

final bloodRepositoryProvider = Provider<BloodRepository>((ref) {
  return BloodRepository(apiClient: ref.watch(apiClientProvider));
});
