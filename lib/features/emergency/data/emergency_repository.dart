import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';

class EmergencyTypeModel {
  const EmergencyTypeModel({
    required this.id,
    required this.code,
    required this.nameEn,
    required this.nameMl,
    required this.descriptionEn,
    required this.descriptionMl,
    required this.icon,
    required this.recommendedVehicleType,
    required this.firstAidDoEn,
    required this.firstAidDoMl,
    required this.firstAidDontEn,
    required this.firstAidDontMl,
  });

  final String id;
  final String code;
  final String nameEn;
  final String nameMl;
  final String descriptionEn;
  final String descriptionMl;
  final String icon;
  final String recommendedVehicleType;
  final List<String> firstAidDoEn;
  final List<String> firstAidDoMl;
  final List<String> firstAidDontEn;
  final List<String> firstAidDontMl;

  String localizedName(String lang) =>
      lang == 'ml' && nameMl.isNotEmpty ? nameMl : nameEn;
  String localizedDescription(String lang) =>
      lang == 'ml' && descriptionMl.isNotEmpty ? descriptionMl : descriptionEn;
  List<String> localizedDos(String lang) =>
      lang == 'ml' && firstAidDoMl.isNotEmpty ? firstAidDoMl : firstAidDoEn;
  List<String> localizedDonts(String lang) =>
      lang == 'ml' && firstAidDontMl.isNotEmpty
          ? firstAidDontMl
          : firstAidDontEn;

  factory EmergencyTypeModel.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return EmergencyTypeModel(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
      nameMl: (json['name_ml'] ?? '').toString(),
      descriptionEn:
          (json['description_en'] ?? json['description'] ?? '').toString(),
      descriptionMl: (json['description_ml'] ?? '').toString(),
      icon: (json['icon'] ?? 'other').toString(),
      recommendedVehicleType:
          (json['recommended_vehicle_type'] ?? 'any').toString(),
      firstAidDoEn: strList(json['first_aid_do_en'] ?? json['first_aid_do']),
      firstAidDoMl: strList(json['first_aid_do_ml']),
      firstAidDontEn:
          strList(json['first_aid_dont_en'] ?? json['first_aid_dont']),
      firstAidDontMl: strList(json['first_aid_dont_ml']),
    );
  }
}

class HelplineModel {
  const HelplineModel({
    required this.id,
    required this.nameEn,
    required this.nameMl,
    required this.number,
    required this.category,
  });

  final String id;
  final String nameEn;
  final String nameMl;
  final String number;
  final String category;

  String localizedName(String lang) =>
      lang == 'ml' && nameMl.isNotEmpty ? nameMl : nameEn;

  factory HelplineModel.fromJson(Map<String, dynamic> json) {
    return HelplineModel(
      id: (json['id'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
      nameMl: (json['name_ml'] ?? '').toString(),
      number: (json['number'] ?? '').toString(),
      category: (json['category'] ?? 'other').toString(),
    );
  }
}

class SosHospitalAlertModel {
  const SosHospitalAlertModel({
    required this.id,
    required this.hospitalName,
    required this.status,
    this.hospitalPhone,
  });

  final String id;
  final String hospitalName;
  final String status;
  final String? hospitalPhone;

  factory SosHospitalAlertModel.fromJson(Map<String, dynamic> json) {
    return SosHospitalAlertModel(
      id: (json['id'] ?? '').toString(),
      hospitalName: (json['hospital_name'] ?? 'Hospital').toString(),
      status: (json['status'] ?? 'sent').toString(),
      hospitalPhone: json['hospital_phone']?.toString(),
    );
  }
}

class EmergencyRequestModel {
  const EmergencyRequestModel({
    required this.id,
    required this.emergencyTypeCode,
    required this.emergencyTypeName,
    required this.status,
    required this.address,
    this.notes,
    this.ambulanceTripId,
    this.hospitalAlerts = const [],
    this.createdAt,
  });

  final String id;
  final String emergencyTypeCode;
  final String emergencyTypeName;
  final String status;
  final String address;
  final String? notes;
  final String? ambulanceTripId;
  final List<SosHospitalAlertModel> hospitalAlerts;
  final DateTime? createdAt;

  bool get isActive => status == 'active' || status == 'acknowledged';

  factory EmergencyRequestModel.fromJson(Map<String, dynamic> json) {
    final et = json['emergency_type'];
    final etCode = et is Map<String, dynamic>
        ? (et['code'] ?? '').toString()
        : (json['emergency_type_code'] ?? et ?? '').toString();
    final etName = et is Map<String, dynamic>
        ? (et['name_en'] ?? et['name'] ?? etCode).toString()
        : (json['emergency_type_name'] ?? etCode).toString();

    final alerts = (json['hospital_alerts'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SosHospitalAlertModel.fromJson)
        .toList();

    return EmergencyRequestModel(
      id: (json['id'] ?? '').toString(),
      emergencyTypeCode: etCode,
      emergencyTypeName: etName,
      status: (json['status'] ?? 'active').toString(),
      address: (json['address'] ?? '').toString(),
      notes: json['notes']?.toString(),
      ambulanceTripId: json['ambulance_trip']?.toString(),
      hospitalAlerts: alerts,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class EmergencyRepository {
  EmergencyRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<List<EmergencyTypeModel>> fetchEmergencyTypes() async {
    try {
      final response = await _api.get<dynamic>(Endpoints.emergencyTypes);
      final data = response.data;
      final list = data is Map<String, dynamic>
          ? (data['results'] as List<dynamic>? ?? const [])
          : (data as List<dynamic>? ?? const []);
      if (list.isNotEmpty) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(EmergencyTypeModel.fromJson)
            .toList();
      }
    } catch (_) {
      // Fallback to offline bundled Kerala first-aid dataset.
    }
    return loadOfflineEmergencyTypes();
  }

  Future<List<EmergencyTypeModel>> loadOfflineEmergencyTypes() async {
    final raw = await rootBundle.loadString('assets/data/first_aid.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EmergencyTypeModel.fromJson)
        .toList();
  }

  Future<List<HelplineModel>> fetchHelplines() async {
    try {
      final response = await _api.get<dynamic>(Endpoints.helplines);
      final data = response.data;
      final list = data is Map<String, dynamic>
          ? (data['results'] as List<dynamic>? ?? const [])
          : (data as List<dynamic>? ?? const []);
      if (list.isNotEmpty) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(HelplineModel.fromJson)
            .toList();
      }
    } catch (_) {
      // Offline fallback to bundled 108/112 helplines.
    }
    final raw = await rootBundle.loadString('assets/data/helplines.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(HelplineModel.fromJson)
        .toList();
  }

  Future<List<HospitalModel>> fetchSuitableHospitals({
    required String emergencyCode,
    required double lat,
    required double lng,
  }) async {
    final response = await _api.get<dynamic>(
      Endpoints.emergencySuitableHospitals(emergencyCode),
      queryParameters: <String, dynamic>{'lat': lat, 'lng': lng},
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ??
            data['hospitals'] as List<dynamic>? ??
            const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(HospitalModel.fromJson)
        .toList();
  }

  Future<EmergencyRequestModel> triggerSos({
    required String emergencyTypeCode,
    required double lat,
    required double lng,
    String address = '',
    String notes = '',
    bool requestAmbulance = true,
    bool alertContacts = true,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.emergencies,
      data: <String, dynamic>{
        'emergency_type_code': emergencyTypeCode,
        'location': <String, dynamic>{'lat': lat, 'lng': lng},
        'address': address,
        'notes': notes,
        'request_ambulance': requestAmbulance,
        'alert_contacts': alertContacts,
      },
    );
    return EmergencyRequestModel.fromJson(response.data ?? const {});
  }

  Future<EmergencyRequestModel> fetchSosDetail(String id) async {
    final response =
        await _api.get<Map<String, dynamic>>(Endpoints.emergencyDetail(id));
    return EmergencyRequestModel.fromJson(response.data ?? const {});
  }

  Future<EmergencyRequestModel> cancelSos(String id) async {
    final response =
        await _api.post<Map<String, dynamic>>(Endpoints.emergencyCancel(id));
    return EmergencyRequestModel.fromJson(response.data ?? const {});
  }

  Future<EmergencyRequestModel> resolveSos(String id) async {
    final response =
        await _api.post<Map<String, dynamic>>(Endpoints.emergencyResolve(id));
    return EmergencyRequestModel.fromJson(response.data ?? const {});
  }
}

final emergencyRepositoryProvider = Provider<EmergencyRepository>((ref) {
  return EmergencyRepository(apiClient: ref.watch(apiClientProvider));
});
