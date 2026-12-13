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

const List<(String, String)> kBloodComponents = [
  ('whole_blood', 'Whole Blood'),
  ('prbc', 'PRBC (Red Cells)'),
  ('platelets', 'Platelets'),
  ('ffp', 'FFP (Plasma)'),
  ('cryo', 'Cryoprecipitate'),
];

double? _parseDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString());
}

class DonorEligibilityModel {
  const DonorEligibilityModel({
    required this.isEligible,
    this.nextEligibleDate,
    this.reasons = const [],
  });

  final bool isEligible;
  final String? nextEligibleDate;
  final List<String> reasons;

  factory DonorEligibilityModel.fromJson(Map<String, dynamic> json) {
    return DonorEligibilityModel(
      isEligible: json['is_eligible'] == true,
      nextEligibleDate: json['next_eligible_date']?.toString(),
      reasons: (json['reasons'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class DonationRecordModel {
  const DonationRecordModel({
    required this.id,
    required this.donatedOn,
    required this.hospitalName,
    required this.units,
    this.isVerified = false,
  });

  final String id;
  final String donatedOn;
  final String hospitalName;
  final int units;
  final bool isVerified;

  factory DonationRecordModel.fromJson(Map<String, dynamic> json) {
    return DonationRecordModel(
      id: (json['id'] ?? '').toString(),
      donatedOn: (json['donated_on'] ?? '').toString(),
      hospitalName: (json['hospital_name'] ?? '').toString(),
      units: (json['units'] as num?)?.toInt() ?? 1,
      isVerified: json['is_verified'] == true,
    );
  }
}

class DonorProfileModel {
  const DonorProfileModel({
    required this.id,
    required this.bloodGroup,
    required this.isAvailable,
    required this.isVerified,
    this.isEligible = true,
    this.nextEligibleDate,
    this.availabilityNote = '',
    this.weightKg,
    this.totalDonations = 0,
    this.lastDonationDate,
    this.districtName,
    this.displayName,
    this.distanceKm,
    this.distanceBand,
    this.lastActive,
  });

  final String id;
  final String bloodGroup;
  final bool isAvailable;
  final bool isVerified;
  final bool isEligible;
  final String? nextEligibleDate;
  final String availabilityNote;
  final double? weightKg;
  final int totalDonations;
  final String? lastDonationDate;
  final String? districtName;
  final String? displayName;
  final double? distanceKm;
  final String? distanceBand;
  final String? lastActive;

  factory DonorProfileModel.fromJson(Map<String, dynamic> json) {
    return DonorProfileModel(
      id: (json['id'] ?? '').toString(),
      bloodGroup: (json['blood_group'] ?? '').toString(),
      isAvailable: json['is_available'] != false,
      isVerified: json['is_verified'] == true,
      isEligible: json['is_eligible'] != false,
      nextEligibleDate: json['next_eligible_date']?.toString(),
      availabilityNote: (json['availability_note'] ?? '').toString(),
      weightKg: _parseDouble(json['weight_kg']),
      totalDonations: (json['total_donations'] as num?)?.toInt() ?? 0,
      lastDonationDate: json['last_donation_date']?.toString(),
      districtName: json['district_name']?.toString(),
      displayName: (json['donor_name'] ?? json['first_name'])?.toString(),
      distanceKm: _parseDouble(json['distance_km']),
      distanceBand: json['distance_band']?.toString(),
      lastActive: json['last_active']?.toString(),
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
    this.patientAge,
    this.component = 'whole_blood',
    this.address = '',
    this.contactName,
    this.contactPhone,
    this.notes,
    this.distanceKm,
    this.lat,
    this.lng,
    this.notifiedCount = 0,
    this.acceptedCount = 0,
    this.isMine = false,
    this.myResponse,
    this.neededBy,
    this.expiresAt,
    this.createdAt,
  });

  final String id;
  final String bloodGroup;
  final String component;
  final int unitsNeeded;
  final int unitsFulfilled;
  final String urgency;
  final String status;
  final String patientName;
  final int? patientAge;
  final String hospitalName;
  final String address;
  final String? contactName;
  final String? contactPhone;
  final String? notes;
  final double? distanceKm;
  final double? lat;
  final double? lng;
  final int notifiedCount;
  final int acceptedCount;
  final bool isMine;
  final String? myResponse;
  final DateTime? neededBy;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  bool get isClosed =>
      status == 'fulfilled' || status == 'cancelled' || status == 'expired';

  String get componentLabel {
    for (final c in kBloodComponents) {
      if (c.$1 == component) return c.$2;
    }
    return component.replaceAll('_', ' ');
  }

  factory BloodRequestModel.fromJson(Map<String, dynamic> json) {
    final hosp = json['hospital'];
    String hName = (json['hospital_name'] ?? '').toString();
    if (hName.isEmpty && hosp is Map<String, dynamic>) {
      hName = (hosp['name'] ?? '').toString();
    }

    final loc = json['location'];
    double? lat;
    double? lng;
    if (loc is Map<String, dynamic>) {
      lat = _parseDouble(loc['lat']);
      lng = _parseDouble(loc['lng']);
    }

    return BloodRequestModel(
      id: (json['id'] ?? '').toString(),
      bloodGroup: (json['blood_group'] ?? '').toString(),
      component: (json['component'] ?? 'whole_blood').toString(),
      unitsNeeded: (json['units_needed'] as num?)?.toInt() ?? 1,
      unitsFulfilled: (json['units_fulfilled'] as num?)?.toInt() ?? 0,
      urgency: (json['urgency'] ?? 'urgent').toString(),
      status: (json['status'] ?? 'open').toString(),
      patientName: (json['patient_name'] ?? '').toString(),
      patientAge: (json['patient_age'] as num?)?.toInt(),
      hospitalName: hName,
      address: (json['address'] ?? '').toString(),
      contactName: json['contact_name']?.toString(),
      contactPhone: json['contact_phone']?.toString(),
      notes: json['notes']?.toString(),
      distanceKm: _parseDouble(json['distance_km']),
      lat: lat,
      lng: lng,
      notifiedCount: (json['notified_count'] as num?)?.toInt() ?? 0,
      acceptedCount: (json['accepted_count'] as num?)?.toInt() ?? 0,
      isMine: json['is_mine'] == true,
      myResponse: json['my_response']?.toString(),
      neededBy: json['needed_by'] != null
          ? DateTime.tryParse(json['needed_by'].toString())
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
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
    this.distanceKm,
    this.etaMinutes,
  });

  final String id;
  final String status;
  final String donorName;
  final String bloodGroup;
  final String? donorPhone;
  final double? distanceKm;
  final int? etaMinutes;

  factory DonorResponseModel.fromJson(Map<String, dynamic> json) {
    final donor = json['donor'];
    String name = (json['donor_name'] ?? '').toString();
    String bg = (json['blood_group'] ?? '').toString();
    String? phone = json['donor_phone']?.toString();

    if (donor is Map<String, dynamic>) {
      if (name.isEmpty) {
        name = (donor['full_name'] ??
                donor['name'] ??
                donor['first_name'] ??
                'Donor')
            .toString();
      }
      if (bg.isEmpty) bg = (donor['blood_group'] ?? '').toString();
      phone ??= (donor['phone'] ?? donor['contact_phone'])?.toString();
    }
    if (name.isEmpty) name = 'Donor';

    return DonorResponseModel(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      donorName: name,
      bloodGroup: bg,
      donorPhone: phone,
      distanceKm: _parseDouble(json['distance_km']),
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

  Future<DonorEligibilityModel?> fetchEligibility() async {
    try {
      final response =
          await _api.get<Map<String, dynamic>>(Endpoints.donorMeEligibility);
      return DonorEligibilityModel.fromJson(response.data ?? const {});
    } catch (_) {
      return null;
    }
  }

  Future<List<DonationRecordModel>> fetchMyDonations() async {
    try {
      final response = await _api.get<dynamic>(Endpoints.donorMeDonations);
      final data = response.data;
      final list = data is Map<String, dynamic>
          ? (data['results'] as List<dynamic>? ?? const [])
          : (data as List<dynamic>? ?? const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(DonationRecordModel.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<DonationRecordModel> logDonation({
    required String donatedOn,
    required String hospitalName,
    int units = 1,
    String? hospitalId,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.donorMeDonations,
      data: <String, dynamic>{
        'donated_on': donatedOn,
        'hospital_name': hospitalName.trim(),
        'units': units,
        if (hospitalId != null && hospitalId.isNotEmpty)
          'hospital_id': hospitalId,
      },
    );
    return DonationRecordModel.fromJson(response.data ?? const {});
  }

  Future<DonorProfileModel> registerOrUpdateDonor({
    required String bloodGroup,
    required double weightKg,
    required bool isAvailable,
    bool isExisting = false,
    bool consent = true,
    String? availabilityNote,
    String? lastDonationDate,
    double? lat,
    double? lng,
  }) async {
    if (isExisting) {
      final payload = <String, dynamic>{
        'is_available': isAvailable,
        'weight_kg': weightKg.toStringAsFixed(1),
        if (availabilityNote != null) 'availability_note': availabilityNote,
        if (lastDonationDate != null && lastDonationDate.isNotEmpty)
          'last_donation_date': lastDonationDate,
        if (lat != null && lng != null)
          'location': <String, double>{'lat': lat, 'lng': lng},
      };
      final response = await _api.patch<Map<String, dynamic>>(
        Endpoints.donorMe,
        data: payload,
      );
      return DonorProfileModel.fromJson(response.data ?? const {});
    }

    final payload = <String, dynamic>{
      'blood_group': bloodGroup,
      'weight_kg': weightKg.toStringAsFixed(1),
      'consent': consent,
      if (lastDonationDate != null && lastDonationDate.isNotEmpty)
        'last_donation_date': lastDonationDate,
      if (lat != null && lng != null)
        'location': <String, double>{'lat': lat, 'lng': lng},
    };
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.donorMe,
      data: payload,
    );
    return DonorProfileModel.fromJson(response.data ?? const {});
  }

  /// Backend updates donor availability via `PATCH /donors/me/`.
  Future<DonorProfileModel> setAvailability(
    bool isAvailable, {
    String? note,
  }) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.donorMe,
      data: <String, dynamic>{
        'is_available': isAvailable,
        if (note != null) 'availability_note': note,
      },
    );
    return DonorProfileModel.fromJson(response.data ?? const {});
  }

  Future<void> withdrawDonor() async {
    await _api.delete<void>(Endpoints.donorMe);
  }

  Future<List<DonorProfileModel>> searchDonors({
    String? bloodGroup,
    double? lat,
    double? lng,
    double? radiusKm,
  }) async {
    final response = await _api.get<dynamic>(
      Endpoints.donorsSearch,
      queryParameters: <String, dynamic>{
        if (bloodGroup != null && bloodGroup.isNotEmpty && bloodGroup != 'ALL')
          'blood_group': bloodGroup,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (radiusKm != null && lat != null && lng != null)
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
    required String contactName,
    required String contactPhone,
    required double lat,
    required double lng,
    String component = 'whole_blood',
    int? patientAge,
    String? hospitalId,
    String? address,
    String? neededBy,
    String? notes,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequests,
      data: <String, dynamic>{
        'blood_group': bloodGroup,
        'component': component,
        'units_needed': unitsNeeded,
        'urgency': urgency,
        'patient_name': patientName.trim(),
        if (patientAge != null) 'patient_age': patientAge,
        if (hospitalId != null && hospitalId.isNotEmpty)
          'hospital_id': hospitalId,
        'hospital_name': hospitalName.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        'contact_name': contactName.trim(),
        'contact_phone': contactPhone.trim(),
        'location': <String, dynamic>{'lat': lat, 'lng': lng},
        if (neededBy != null && neededBy.isNotEmpty) 'needed_by': neededBy,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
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

  /// Backend expects `action: "accept" | "decline"` (not `status`).
  Future<void> respondToRequest({
    required String requestId,
    required String action,
    String reason = '',
  }) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequestRespond(requestId),
      data: <String, dynamic>{
        'action': action,
        if (reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  Future<void> fulfilRequest(
    String requestId, {
    required int unitsFulfilled,
    List<String> donorResponseIds = const [],
  }) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequestFulfil(requestId),
      data: <String, dynamic>{
        'units_fulfilled': unitsFulfilled,
        if (donorResponseIds.isNotEmpty) 'donor_response_ids': donorResponseIds,
      },
    );
  }

  Future<void> cancelRequest(String requestId, {String reason = ''}) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.bloodRequestCancel(requestId),
      data: <String, dynamic>{'reason': reason},
    );
  }
}

final bloodRepositoryProvider = Provider<BloodRepository>((ref) {
  return BloodRepository(apiClient: ref.watch(apiClientProvider));
});
