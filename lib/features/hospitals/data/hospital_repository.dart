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
      totalBeds:
          ((json['total'] ?? json['total_beds']) as num?)?.toInt() ?? 0,
      availableBeds:
          ((json['available'] ?? json['available_beds']) as num?)?.toInt() ?? 0,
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

class FacilityItemModel {
  const FacilityItemModel({
    required this.code,
    required this.name,
    required this.category,
    this.isAvailable = true,
    this.quantity,
    this.notes = '',
    this.icon = '',
    this.updatedAt,
  });

  final String code;
  final String name;
  final String category;
  final bool isAvailable;
  final int? quantity;
  final String notes;
  final String icon;
  final DateTime? updatedAt;

  factory FacilityItemModel.fromJson(Map<String, dynamic> json) {
    return FacilityItemModel(
      code: (json['code'] ?? '').toString(),
      name: (json['name_en'] ?? json['name'] ?? json['code'] ?? '').toString(),
      category: (json['category'] ?? 'other').toString(),
      isAvailable: json['is_available'] != false,
      quantity: (json['quantity'] as num?)?.toInt(),
      notes: (json['notes'] ?? '').toString(),
      icon: (json['icon'] ?? '').toString(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}

class SpecialtyItemModel {
  const SpecialtyItemModel({
    required this.id,
    required this.slug,
    required this.name,
    this.icon = '',
  });

  final String id;
  final String slug;
  final String name;
  final String icon;

  factory SpecialtyItemModel.fromJson(Map<String, dynamic> json) {
    return SpecialtyItemModel(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      name: (json['name_en'] ?? json['name'] ?? json['slug'] ?? '').toString(),
      icon: (json['icon'] ?? '').toString(),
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
    this.ownership = 'private',
    this.locality = '',
    this.pincode = '',
    this.phoneEmergency,
    this.altPhones = const [],
    this.email = '',
    this.website = '',
    this.districtName,
    this.districtCode,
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
    this.keyFacilities = const [],
    this.facilities = const [],
    this.facilityNames = const [],
    this.specialties = const [],
    this.specialtyNames = const [],
    this.matchedFacilities = const [],
    this.missingFacilities = const [],
    this.bedsUpdatedAt,
    this.photoUrl,
  });

  final String id;
  final String nameEn;
  final String nameMl;
  final String hospitalType;
  final String ownership;
  final String address;
  final String locality;
  final String pincode;
  final String phonePrimary;
  final String? phoneEmergency;
  final List<String> altPhones;
  final String email;
  final String website;
  final String? districtName;
  final String? districtCode;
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
  final List<String> keyFacilities;
  final List<FacilityItemModel> facilities;
  final List<String> facilityNames;
  final List<SpecialtyItemModel> specialties;
  final List<String> specialtyNames;
  final List<String> matchedFacilities;
  final List<String> missingFacilities;
  final DateTime? bedsUpdatedAt;
  final String? photoUrl;

  String localizedName(String lang) =>
      lang == 'ml' && nameMl.isNotEmpty ? nameMl : nameEn;

  String get fullAddress {
    final parts = <String>[
      if (address.trim().isNotEmpty) address.trim(),
      if (locality.trim().isNotEmpty &&
          !address.toLowerCase().contains(locality.trim().toLowerCase()))
        locality.trim(),
      if (districtName != null &&
          districtName!.trim().isNotEmpty &&
          !address.toLowerCase().contains(districtName!.trim().toLowerCase()) &&
          !locality.toLowerCase().contains(districtName!.trim().toLowerCase()))
        districtName!.trim(),
      if (pincode.trim().isNotEmpty) pincode.trim(),
    ];
    return parts.join(', ');
  }

  String get displayType {
    switch (hospitalType) {
      case 'medical_college':
        return 'Medical College';
      case 'general':
        return 'General Hospital';
      case 'district':
        return 'District Hospital';
      case 'taluk':
        return 'Taluk Hospital';
      case 'chc':
        return 'CHC';
      case 'phc':
        return 'PHC';
      case 'fhc':
        return 'FHC';
      case 'esi':
        return 'ESI Hospital';
      case 'private_multispeciality':
        return 'Multispeciality';
      case 'cooperative':
        return 'Cooperative';
      case 'clinic':
        return 'Clinic';
      case 'private':
        return 'Private Hospital';
      default:
        return hospitalType.replaceAll('_', ' ');
    }
  }

  String get displayOwnership {
    switch (ownership) {
      case 'government':
        return 'Govt';
      case 'private':
        return 'Private';
      case 'cooperative':
        return 'Co-op';
      case 'ngo':
        return 'NGO';
      default:
        return ownership;
    }
  }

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

    final keyFacList = (json['key_facilities'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    final rawFacilities = json['facilities'] as List<dynamic>? ?? const [];
    final detailedFacs = rawFacilities
        .whereType<Map<String, dynamic>>()
        .map(FacilityItemModel.fromJson)
        .toList();
    final facNames = rawFacilities
        .map(
          (e) => e is Map<String, dynamic>
              ? (e['name_en'] ?? e['name'] ?? e['code'] ?? '').toString()
              : e.toString(),
        )
        .where((s) => s.isNotEmpty)
        .toList();

    final rawSpecs = json['specialties'] as List<dynamic>? ?? const [];
    final detailedSpecs = rawSpecs
        .whereType<Map<String, dynamic>>()
        .map(SpecialtyItemModel.fromJson)
        .toList();
    final specNames = rawSpecs
        .map(
          (e) => e is Map<String, dynamic>
              ? (e['name_en'] ?? e['name'] ?? e['slug'] ?? '').toString()
              : e.toString(),
        )
        .where((s) => s.isNotEmpty)
        .toList();

    final matched = (json['matched_facilities'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();
    final missing = (json['missing_facilities'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    final altPhones = (json['alt_phones'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    final district = json['district'];
    String? dName;
    String? dCode;
    if (district is Map<String, dynamic>) {
      dName = (district['name_en'] ?? district['name'])?.toString();
      dCode = district['code']?.toString();
    } else if (district is String) {
      dName = district;
    }

    int icu = (json['icu_beds_available'] as num?)?.toInt() ?? 0;
    int gen = (json['general_beds_available'] as num?)?.toInt() ?? 0;
    DateTime? latestUpdate =
        (json['data_updated_at'] ?? json['beds_updated_at']) != null
            ? DateTime.tryParse(
                (json['data_updated_at'] ?? json['beds_updated_at']).toString(),
              )
            : null;

    for (final b in bedsList) {
      if (b.bedType == 'icu' && icu == 0) icu = b.availableBeds;
      if (b.bedType == 'general' && gen == 0) gen = b.availableBeds;
      if (b.updatedAt != null &&
          (latestUpdate == null || b.updatedAt!.isAfter(latestUpdate))) {
        latestUpdate = b.updatedAt;
      }
    }

    final hasBlood = json['has_blood_bank'] == true ||
        keyFacList.contains('BLOOD_BANK') ||
        detailedFacs.any((f) => f.code == 'BLOOD_BANK' && f.isAvailable) ||
        stockList.isNotEmpty;

    return HospitalModel(
      id: (json['id'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
      nameMl: (json['name_ml'] ?? '').toString(),
      hospitalType: (json['hospital_type'] ?? 'private').toString(),
      ownership: (json['ownership'] ?? 'private').toString(),
      address: (json['address_line'] ?? json['address'] ?? '').toString(),
      locality: (json['locality'] ?? '').toString(),
      pincode: (json['pincode'] ?? '').toString(),
      phonePrimary: (json['phone'] ?? json['phone_primary'] ?? '').toString(),
      phoneEmergency:
          (json['emergency_phone'] ?? json['phone_emergency'])?.toString(),
      altPhones: altPhones,
      email: (json['email'] ?? '').toString(),
      website: (json['website'] ?? '').toString(),
      districtName: dName,
      districtCode: dCode,
      lat: lat,
      lng: lng,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      is24x7: json['is_24x7'] == true,
      hasEmergency:
          json['has_emergency_dept'] == true || json['has_emergency'] == true,
      hasBloodBank: hasBlood,
      isVerified: json['is_verified'] == true,
      icuAvailable: icu,
      generalAvailable: gen,
      beds: bedsList,
      bloodStock: stockList,
      keyFacilities: keyFacList,
      facilities: detailedFacs,
      facilityNames: facNames,
      specialties: detailedSpecs,
      specialtyNames: specNames,
      matchedFacilities: matched,
      missingFacilities: missing,
      bedsUpdatedAt: latestUpdate,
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
    double? radiusKm,
    String? query,
    String? districtCode,
    String? hospitalType,
    String? ownership,
    String? specialtySlug,
    bool? is24x7,
    bool? emergencyOnly,
    bool? icuAvailable,
    bool? bloodBankOnly,
    String? facilityCode,
  }) async {
    final effectiveFacility = (facilityCode != null && facilityCode.isNotEmpty)
        ? facilityCode
        : (bloodBankOnly == true ? 'BLOOD_BANK' : null);

    final params = <String, dynamic>{
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (radiusKm != null && lat != null && lng != null) 'radius_km': radiusKm,
      if (query != null && query.trim().isNotEmpty) 'search': query.trim(),
      if (districtCode != null && districtCode.isNotEmpty)
        'district': districtCode,
      if (hospitalType != null && hospitalType.isNotEmpty)
        'hospital_type': hospitalType,
      if (ownership != null && ownership.isNotEmpty) 'ownership': ownership,
      if (specialtySlug != null && specialtySlug.isNotEmpty)
        'specialty': specialtySlug,
      if (is24x7 == true) 'is_24x7': true,
      if (emergencyOnly == true) 'has_emergency_dept': true,
      if (icuAvailable == true) 'icu_available': true,
      if (effectiveFacility != null) 'facility': effectiveFacility,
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

  Future<HospitalModel> fetchHospitalDetail(
    String id, {
    double? lat,
    double? lng,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.hospitalDetail(id),
      queryParameters: (lat != null && lng != null)
          ? <String, dynamic>{'lat': lat, 'lng': lng}
          : null,
    );
    return HospitalModel.fromJson(response.data ?? const {});
  }

  Future<List<HospitalModel>> fetchBloodBanks({
    double? lat,
    double? lng,
    double? radiusKm,
    String? bloodGroup,
  }) async {
    final response = await _api.get<dynamic>(
      Endpoints.bloodBanks,
      queryParameters: <String, dynamic>{
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (radiusKm != null && lat != null && lng != null)
          'radius_km': radiusKm,
        if (bloodGroup != null && bloodGroup.isNotEmpty && bloodGroup != 'ALL')
          'blood_group': bloodGroup,
      },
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

  Future<List<FacilityItemModel>> fetchFacilities() async {
    final response = await _api.get<dynamic>(Endpoints.facilities);
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(FacilityItemModel.fromJson)
        .toList();
  }

  Future<List<SpecialtyItemModel>> fetchSpecialties() async {
    final response = await _api.get<dynamic>(Endpoints.specialties);
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(SpecialtyItemModel.fromJson)
        .toList();
  }

  Future<HospitalModel> registerHospital({
    required String nameEn,
    required String districtCode,
    required String addressLine,
    required String phone,
    String hospitalType = 'private',
    String ownership = 'private',
    String? locality,
    String? pincode,
    String? emergencyPhone,
    String? email,
    bool is24x7 = true,
    bool hasEmergencyDept = true,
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
        'is_24x7': is24x7,
        'has_emergency_dept': hasEmergencyDept,
        if (locality != null && locality.trim().isNotEmpty)
          'locality': locality.trim(),
        if (pincode != null && pincode.trim().isNotEmpty)
          'pincode': pincode.trim(),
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
