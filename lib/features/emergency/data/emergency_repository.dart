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
    this.colorHex = '#C62828',
    this.priority = 99,
    this.requiredFacilities = const [],
    this.contentVersion = 1,
  });

  final String id;
  final String code;
  final String nameEn;
  final String nameMl;
  final String descriptionEn;
  final String descriptionMl;
  final String icon;
  final String colorHex;
  final int priority;
  final List<String> requiredFacilities;
  final String recommendedVehicleType;
  final List<String> firstAidDoEn;
  final List<String> firstAidDoMl;
  final List<String> firstAidDontEn;
  final List<String> firstAidDontMl;
  final int contentVersion;

  String localizedName(String lang) =>
      lang == 'ml' && nameMl.isNotEmpty ? nameMl : nameEn;
  String localizedDescription(String lang) =>
      lang == 'ml' && descriptionMl.isNotEmpty ? descriptionMl : descriptionEn;
  List<String> localizedDos(String lang) {
    if (lang == 'ml' && firstAidDoMl.isNotEmpty) return firstAidDoMl;
    if (firstAidDoEn.isNotEmpty) return firstAidDoEn;
    return firstAidDoMl;
  }

  List<String> localizedDonts(String lang) {
    if (lang == 'ml' && firstAidDontMl.isNotEmpty) return firstAidDontMl;
    if (firstAidDontEn.isNotEmpty) return firstAidDontEn;
    return firstAidDontMl;
  }

  /// Merges missing bilingual first-aid steps or descriptions from a fallback
  /// (e.g. bundled offline dataset) so instructions are never blank.
  EmergencyTypeModel mergeFallback(EmergencyTypeModel fallback) {
    return EmergencyTypeModel(
      id: id.isNotEmpty ? id : fallback.id,
      code: code.isNotEmpty ? code : fallback.code,
      nameEn: nameEn.isNotEmpty ? nameEn : fallback.nameEn,
      nameMl: nameMl.isNotEmpty ? nameMl : fallback.nameMl,
      descriptionEn:
          descriptionEn.isNotEmpty ? descriptionEn : fallback.descriptionEn,
      descriptionMl:
          descriptionMl.isNotEmpty ? descriptionMl : fallback.descriptionMl,
      icon: icon.isNotEmpty ? icon : fallback.icon,
      colorHex: colorHex.isNotEmpty ? colorHex : fallback.colorHex,
      priority: priority != 99 ? priority : fallback.priority,
      requiredFacilities: requiredFacilities.isNotEmpty
          ? requiredFacilities
          : fallback.requiredFacilities,
      recommendedVehicleType: recommendedVehicleType.isNotEmpty
          ? recommendedVehicleType
          : fallback.recommendedVehicleType,
      firstAidDoEn:
          firstAidDoEn.isNotEmpty ? firstAidDoEn : fallback.firstAidDoEn,
      firstAidDoMl:
          firstAidDoMl.isNotEmpty ? firstAidDoMl : fallback.firstAidDoMl,
      firstAidDontEn:
          firstAidDontEn.isNotEmpty ? firstAidDontEn : fallback.firstAidDontEn,
      firstAidDontMl:
          firstAidDontMl.isNotEmpty ? firstAidDontMl : fallback.firstAidDontMl,
      contentVersion: contentVersion,
    );
  }

  factory EmergencyTypeModel.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return const [];
    }

    // Backend returns nested `first_aid: { do: [...], dont: [...] }`, and with
    // `?lang=all` also returns `first_aid_en` and `first_aid_ml`.
    // Offline bundled JSON uses flat `first_aid_do_en` / `first_aid_dont_en`.
    final firstAid = json['first_aid'];
    final firstAidEn = json['first_aid_en'];
    final firstAidMl = json['first_aid_ml'];

    final doEn = strList(
      (firstAidEn is Map<String, dynamic> ? firstAidEn['do'] : null) ??
          json['first_aid_do_en'] ??
          json['first_aid_do'] ??
          (firstAid is Map<String, dynamic> ? firstAid['do'] : null),
    );
    final doMl = strList(
      (firstAidMl is Map<String, dynamic> ? firstAidMl['do'] : null) ??
          json['first_aid_do_ml'],
    );
    final dontEn = strList(
      (firstAidEn is Map<String, dynamic> ? firstAidEn['dont'] : null) ??
          json['first_aid_dont_en'] ??
          json['first_aid_dont'] ??
          (firstAid is Map<String, dynamic> ? firstAid['dont'] : null),
    );
    final dontMl = strList(
      (firstAidMl is Map<String, dynamic> ? firstAidMl['dont'] : null) ??
          json['first_aid_dont_ml'],
    );

    return EmergencyTypeModel(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
      nameMl: (json['name_ml'] ?? '').toString(),
      descriptionEn:
          (json['description_en'] ?? json['description'] ?? '').toString(),
      descriptionMl: (json['description_ml'] ?? '').toString(),
      icon: (json['icon'] ?? 'other').toString(),
      colorHex: (json['color'] ?? '#C62828').toString(),
      priority: (json['priority'] as num?)?.toInt() ?? 99,
      requiredFacilities: strList(json['required_facilities']),
      recommendedVehicleType:
          (json['recommended_vehicle_type'] ?? 'any').toString(),
      firstAidDoEn: doEn,
      firstAidDoMl: doMl,
      firstAidDontEn: dontEn,
      firstAidDontMl: dontMl,
      contentVersion: (json['content_version'] as num?)?.toInt() ?? 1,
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
    this.hospitalId,
    this.hospitalPhone,
    this.distanceKm,
    this.responseNote,
  });

  final String id;
  final String? hospitalId;
  final String hospitalName;
  final String status;
  final String? hospitalPhone;
  final double? distanceKm;
  final String? responseNote;

  factory SosHospitalAlertModel.fromJson(Map<String, dynamic> json) {
    final hosp = json['hospital'];
    String name = (json['hospital_name'] ?? '').toString();
    String? phone = json['hospital_phone']?.toString();
    String? hospId = json['hospital_id']?.toString();
    if (hosp is Map<String, dynamic>) {
      if (name.isEmpty) {
        name = (hosp['name'] ?? hosp['name_en'] ?? 'Hospital').toString();
      }
      phone ??= (hosp['emergency_phone'] ?? hosp['phone'])?.toString();
      hospId ??= hosp['id']?.toString();
    }
    if (name.isEmpty) name = 'Hospital';

    final rawDist = json['distance_km'];
    final dist = rawDist is num
        ? rawDist.toDouble()
        : (rawDist != null ? double.tryParse(rawDist.toString()) : null);

    return SosHospitalAlertModel(
      id: (json['id'] ?? '').toString(),
      hospitalId: hospId,
      hospitalName: name,
      status: (json['status'] ?? 'sent').toString(),
      hospitalPhone: phone,
      distanceKm: dist,
      responseNote: json['response_note']?.toString(),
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
    this.description,
    this.forSelf = true,
    this.patientName,
    this.patientCount = 1,
    this.ambulanceTripId,
    this.ambulanceTripStatus,
    this.hospitalAlerts = const [],
    this.createdAt,
  });

  final String id;
  final String emergencyTypeCode;
  final String emergencyTypeName;
  final String status;
  final String address;
  final String? description;
  final bool forSelf;
  final String? patientName;
  final int patientCount;
  final String? ambulanceTripId;
  final String? ambulanceTripStatus;
  final List<SosHospitalAlertModel> hospitalAlerts;
  final DateTime? createdAt;

  /// Backwards-compatible alias for `description`.
  String? get notes => description;

  bool get isActive => status == 'active' || status == 'acknowledged';

  factory EmergencyRequestModel.fromJson(Map<String, dynamic> json) {
    final et = json['emergency_type'];
    final etCode = et is Map<String, dynamic>
        ? (et['code'] ?? '').toString()
        : (json['emergency_type_code'] ?? et ?? '').toString();
    final etName = et is Map<String, dynamic>
        ? (et['name'] ?? et['name_en'] ?? etCode).toString()
        : (json['emergency_type_name'] ?? etCode).toString();

    final rawAlerts =
        (json['alerts'] ?? json['hospital_alerts']) as List<dynamic>? ??
            const [];
    final alerts = rawAlerts
        .whereType<Map<String, dynamic>>()
        .map(SosHospitalAlertModel.fromJson)
        .toList();

    final trip = json['trip'];
    String? tripId = json['ambulance_trip']?.toString();
    String? tripStatus;
    if (trip is Map<String, dynamic>) {
      tripId ??= trip['id']?.toString();
      tripStatus = trip['status']?.toString();
    }

    return EmergencyRequestModel(
      id: (json['id'] ?? '').toString(),
      emergencyTypeCode: etCode,
      emergencyTypeName: etName,
      status: (json['status'] ?? 'active').toString(),
      address: (json['address'] ?? '').toString(),
      description: (json['description'] ?? json['notes'])?.toString(),
      forSelf: json['for_self'] != false,
      patientName: json['patient_name']?.toString(),
      patientCount: (json['patient_count'] as num?)?.toInt() ?? 1,
      ambulanceTripId: tripId,
      ambulanceTripStatus: tripStatus,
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
    List<EmergencyTypeModel> offline = const [];
    try {
      offline = await loadOfflineEmergencyTypes();
    } catch (_) {}

    final offlineByCode = <String, EmergencyTypeModel>{
      for (final item in offline) item.code: item,
    };

    try {
      final response = await _api.get<dynamic>(
        Endpoints.emergencyTypes,
        queryParameters: const <String, dynamic>{'lang': 'all'},
      );
      final data = response.data;
      final list = data is Map<String, dynamic>
          ? (data['results'] as List<dynamic>? ?? const [])
          : (data as List<dynamic>? ?? const []);
      if (list.isNotEmpty) {
        final parsed = list
            .whereType<Map<String, dynamic>>()
            .map(EmergencyTypeModel.fromJson)
            .map((t) {
          final fb = offlineByCode[t.code];
          return fb != null ? t.mergeFallback(fb) : t;
        }).toList()
          ..sort((a, b) => a.priority.compareTo(b.priority));
        return parsed;
      }
    } catch (_) {
      // Fallback to offline bundled Kerala first-aid dataset.
    }
    return offline;
  }

  Future<List<EmergencyTypeModel>> loadOfflineEmergencyTypes() async {
    final raw = await rootBundle.loadString('assets/data/first_aid.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EmergencyTypeModel.fromJson)
        .toList();
  }

  Future<List<HelplineModel>> fetchHelplines({
    double? lat,
    double? lng,
  }) async {
    try {
      final response = await _api.get<dynamic>(
        Endpoints.helplines,
        queryParameters: (lat != null && lng != null)
            ? <String, dynamic>{'lat': lat, 'lng': lng}
            : null,
      );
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

  Future<EmergencyRequestModel?> fetchActiveEmergency() async {
    try {
      final response = await _api.get<dynamic>(Endpoints.activeEmergency);
      if (response.statusCode == 204 ||
          response.data == null ||
          response.data is! Map<String, dynamic> ||
          (response.data as Map<String, dynamic>).isEmpty) {
        return null;
      }
      return EmergencyRequestModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<EmergencyRequestModel> triggerSos({
    required String emergencyTypeCode,
    required double lat,
    required double lng,
    String address = '',
    String description = '',
    bool forSelf = true,
    String patientName = '',
    int patientCount = 1,
    bool requestAmbulance = true,
    bool notifyContacts = true,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.emergencies,
      data: <String, dynamic>{
        'emergency_type': emergencyTypeCode,
        'location': <String, dynamic>{'lat': lat, 'lng': lng},
        'address': address,
        if (description.trim().isNotEmpty) 'description': description.trim(),
        'for_self': forSelf,
        if (patientName.trim().isNotEmpty) 'patient_name': patientName.trim(),
        'patient_count': patientCount,
        'request_ambulance': requestAmbulance,
        'notify_contacts': notifyContacts,
      },
    );
    return EmergencyRequestModel.fromJson(response.data ?? const {});
  }

  Future<EmergencyRequestModel> fetchSosDetail(String id) async {
    final response =
        await _api.get<Map<String, dynamic>>(Endpoints.emergencyDetail(id));
    return EmergencyRequestModel.fromJson(response.data ?? const {});
  }

  Future<EmergencyRequestModel> cancelSos(String id, {String reason = ''}) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.emergencyCancel(id),
      data: <String, dynamic>{'reason': reason},
    );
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
