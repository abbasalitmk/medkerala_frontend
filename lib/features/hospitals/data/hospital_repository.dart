import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';

class BedSummaryModel {
  const BedSummaryModel({
    required this.bedType,
    required this.totalBeds,
    required this.availableBeds,
    this.updatedAt,
  });

  final String bedType;
  final int totalBeds;
  final int availableBeds;
  final DateTime? updatedAt;

  factory BedSummaryModel.fromJson(Map<String, dynamic> json) {
    return BedSummaryModel(
      bedType: (json['bed_type'] ?? '').toString(),
      totalBeds: (json['total_beds'] as num?)?.toInt() ?? 0,
      availableBeds: (json['available_beds'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}

class BloodStockModel {
  const BloodStockModel({
    required this.bloodGroup,
    required this.component,
    required this.units,
    this.updatedAt,
  });

  final String bloodGroup;
  final String component;
  final int units;
  final DateTime? updatedAt;

  factory BloodStockModel.fromJson(Map<String, dynamic> json) {
    return BloodStockModel(
      bloodGroup: (json['blood_group'] ?? '').toString(),
      component: (json['component'] ?? 'whole_blood').toString(),
      units: (json['units'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}

class HospitalModel {
  const HospitalModel({
    required this.id,
    required this.nameEn,
    required this.nameMl,
    required this.hospitalType,
    required this.address,
    required this.phonePrimary,
    this.phoneEmergency,
    this.districtName,
    this.lat,
    this.lng,
    this.distanceKm,
    this.is24x7 = false,
    this.hasEmergency = false,
    this.hasBloodBank = false,
    this.isVerified = false,
    this.icuAvailable = 0,
    this.generalAvailable = 0,
    this.beds = const [],
    this.bloodStock = const [],
    this.facilityNames = const [],
    this.specialtyNames = const [],
    this.bedsUpdatedAt,
    this.photoUrl,
  });

  final String id;
  final String nameEn;
  final String nameMl;
  final String hospitalType;
  final String address;
  final String phonePrimary;
  final String? phoneEmergency;
  final String? districtName;
  final double? lat;
  final double? lng;
  final double? distanceKm;
  final bool is24x7;
  final bool hasEmergency;
  final bool hasBloodBank;
  final bool isVerified;
  final int icuAvailable;
  final int generalAvailable;
  final List<BedSummaryModel> beds;
  final List<BloodStockModel> bloodStock;
  final List<String> facilityNames;
  final List<String> specialtyNames;
  final DateTime? bedsUpdatedAt;
  final String? photoUrl;

  String localizedName(String lang) =>
      lang == 'ml' && nameMl.isNotEmpty ? nameMl : nameEn;

  factory HospitalModel.fromJson(Map<String, dynamic> json) {
    final loc = json['location'];
    double? lat;
    double? lng;
    if (loc is Map<String, dynamic>) {
      lat = (loc['lat'] as num?)?.toDouble();
      lng = (loc['lng'] as num?)?.toDouble();
    }

    final bedsList = (json['beds'] as List<dynamic>? ??
            json['bed_availability'] as List<dynamic>? ??
            const [])
        .whereType<Map<String, dynamic>>()
        .map(BedSummaryModel.fromJson)
        .toList();

    final stockList = (json['blood_stock'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(BloodStockModel.fromJson)
        .toList();

    final facList = (json['facilities'] as List<dynamic>? ?? const [])
        .map((e) => e is Map<String, dynamic>
            ? (e['name_en'] ?? e['name'] ?? e['code'] ?? '').toString()
            : e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    final specList = (json['specialties'] as List<dynamic>? ?? const [])
        .map((e) => e is Map<String, dynamic>
            ? (e['name_en'] ?? e['name'] ?? e['code'] ?? '').toString()
            : e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    final district = json['district'];
    final dName = district is Map<String, dynamic>
        ? (district['name_en'] ?? district['name'])?.toString()
        : district?.toString();

    int icu = (json['icu_beds_available'] as num?)?.toInt() ?? 0;
    int gen = (json['general_beds_available'] as num?)?.toInt() ?? 0;
    DateTime? latestBedUpdate = json['beds_updated_at'] != null
        ? DateTime.tryParse(json['beds_updated_at'].toString())
        : null;

    for (final b in bedsList) {
      if (b.bedType == 'icu' && icu == 0) icu = b.availableBeds;
      if (b.bedType == 'general' && gen == 0) gen = b.availableBeds;
      if (b.updatedAt != null &&
          (latestBedUpdate == null || b.updatedAt!.isAfter(latestBedUpdate))) {
        latestBedUpdate = b.updatedAt;
      }
    }

    return HospitalModel(
      id: (json['id'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
      nameMl: (json['name_ml'] ?? '').toString(),
      hospitalType: (json['hospital_type'] ?? 'private').toString(),
      address: (json['address_line'] ?? json['address'] ?? '').toString(),
      phonePrimary: (json['phone'] ?? json['phone_primary'] ?? '').toString(),
      phoneEmergency:
          (json['emergency_phone'] ?? json['phone_emergency'])?.toString(),
      districtName: dName,
      lat: lat,
      lng: lng,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      is24x7: json['is_24x7'] == true,
      hasEmergency:
          json['has_emergency_dept'] == true || json['has_emergency'] == true,
      hasBloodBank: json['has_blood_bank'] == true,
      isVerified: json['is_verified'] == true,
      icuAvailable: icu,
      generalAvailable: gen,
      beds: bedsList,
      bloodStock: stockList,
      facilityNames: facList,
      specialtyNames: specList,
      bedsUpdatedAt: latestBedUpdate,
      photoUrl: json['photo_url']?.toString(),
    );
  }
}

class HospitalRepository {
  HospitalRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<List<HospitalModel>> searchHospitals({
    double? lat,
    double? lng,
    double radiusKm = 50,
    String? query,
    String? districtCode,
    bool? emergencyOnly,
    bool? icuAvailable,
    bool? bloodBankOnly,
    String? facilityCode,
  }) async {
    final params = <String, dynamic>{
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (lat != null && lng != null) 'radius_km': radiusKm,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (districtCode != null && districtCode.isNotEmpty)
        'district': districtCode,
      if (emergencyOnly == true) 'has_emergency': true,
      if (icuAvailable == true) 'icu_available': true,
      if (bloodBankOnly == true) 'has_blood_bank': true,
      if (facilityCode != null && facilityCode.isNotEmpty)
        'facility': facilityCode,
    };
    final response = await _api.get<dynamic>(
      Endpoints.hospitals,
      queryParameters: params,
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(HospitalModel.fromJson)
        .toList();
  }

  Future<HospitalModel> fetchHospitalDetail(String id) async {
    final response =
        await _api.get<Map<String, dynamic>>(Endpoints.hospitalDetail(id));
    return HospitalModel.fromJson(response.data ?? const {});
  }

  Future<HospitalModel> registerHospital({
    required String nameEn,
    required String districtCode,
    required String addressLine,
    required String phone,
    String hospitalType = 'private',
    String ownership = 'private',
    String? emergencyPhone,
    String? email,
    double? lat,
    double? lng,
    List<String> facilityCodes = const [],
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.hospitalRegister,
      data: <String, dynamic>{
        'name_en': nameEn.trim(),
        'district_code': districtCode,
        'address_line': addressLine.trim(),
        'phone': phone.trim(),
        'hospital_type': hospitalType,
        'ownership': ownership,
        if (emergencyPhone != null && emergencyPhone.trim().isNotEmpty)
          'emergency_phone': emergencyPhone.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (lat != null && lng != null)
          'location': <String, double>{'lat': lat, 'lng': lng},
        'facility_codes': facilityCodes,
      },
    );
    final raw = response.data ?? const <String, dynamic>{};
    final hosp = raw['hospital'];
    return HospitalModel.fromJson(
      hosp is Map<String, dynamic> ? hosp : raw,
    );
  }
}

final hospitalRepositoryProvider = Provider<HospitalRepository>((ref) {
  return HospitalRepository(apiClient: ref.watch(apiClientProvider));
});
