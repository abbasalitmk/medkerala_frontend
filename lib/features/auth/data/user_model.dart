class DistrictModel {
  const DistrictModel({
    required this.id,
    required this.code,
    required this.nameEn,
    required this.nameMl,
    this.centroidLat,
    this.centroidLng,
  });

  final String id;
  final String code;
  final String nameEn;
  final String nameMl;
  final double? centroidLat;
  final double? centroidLng;

  String localizedName(String languageCode) =>
      languageCode == 'ml' && nameMl.isNotEmpty ? nameMl : nameEn;

  factory DistrictModel.fromJson(Map<String, dynamic> json) {
    final centroid = json['centroid'];
    return DistrictModel(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
      nameMl: (json['name_ml'] ?? '').toString(),
      centroidLat: centroid is Map<String, dynamic>
          ? (centroid['lat'] as num?)?.toDouble()
          : null,
      centroidLng: centroid is Map<String, dynamic>
          ? (centroid['lng'] as num?)?.toDouble()
          : null,
    );
  }
}

class EmergencyContactModel {
  const EmergencyContactModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    this.isPrimary = false,
    this.isAppUser = false,
  });

  final String id;
  final String name;
  final String phone;
  final String relation;
  final bool isPrimary;
  final bool isAppUser;

  /// Backwards-compatible alias for `relation`.
  String get relationship => relation;

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    return EmergencyContactModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      relation: (json['relation'] ?? json['relationship'] ?? 'other').toString(),
      isPrimary: json['is_primary'] == true,
      isAppUser: json['is_app_user'] == true,
    );
  }
}

class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.role,
    this.isGuest = false,
    this.deviceId,
    this.phone,
    this.email,
    this.districtId,
    this.districtCode,
    this.districtName,
    this.preferredLanguage = 'en',
    this.gender,
    this.dateOfBirth,
    this.isPhoneVerified = false,
    this.isProfileComplete = false,
    this.isDonor = false,
    this.donorProfileId,
    this.donorBloodGroup,
    this.isSosBlocked = false,
    this.lastKnownLat,
    this.lastKnownLng,
    this.avatarUrl,
    this.notificationPreferences = const <String, bool>{
      'blood_requests': true,
      'trip_updates': true,
      'broadcasts': true,
    },
  });

  final String id;
  final String fullName;
  final String role;
  final bool isGuest;
  final String? deviceId;
  final String? phone;
  final String? email;
  final String? districtId;
  final String? districtCode;
  final String? districtName;
  final String preferredLanguage;
  final String? gender;
  final String? dateOfBirth;
  final bool isPhoneVerified;
  final bool isProfileComplete;
  final bool isDonor;
  final String? donorProfileId;
  final String? donorBloodGroup;
  final bool isSosBlocked;
  final double? lastKnownLat;
  final double? lastKnownLng;
  final String? avatarUrl;
  final Map<String, bool> notificationPreferences;

  bool get isDriver => role == 'ambulance_driver';
  bool get isAdmin => role == 'admin';
  bool get isSignedInAccount => !isGuest && id.isNotEmpty;
  bool get needsProfileSetup => !isGuest && fullName.trim().isEmpty;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final district = json['district'];
    String? dId;
    String? dCode;
    String? dName;
    if (district is Map<String, dynamic>) {
      dId = district['id']?.toString();
      dCode = district['code']?.toString();
      dName = (district['name_en'] ?? district['name'])?.toString();
    } else if (district is String) {
      dCode = district;
    }

    final donor = json['donor_profile'];
    final isDonorFlag = json['is_donor'] == true || donor is Map;
    final donorBg = donor is Map<String, dynamic>
        ? donor['blood_group']?.toString()
        : json['blood_group']?.toString();

    final lastLoc = json['last_known_location'];
    final lastLat = lastLoc is Map<String, dynamic>
        ? (lastLoc['lat'] as num?)?.toDouble()
        : null;
    final lastLng = lastLoc is Map<String, dynamic>
        ? (lastLoc['lng'] as num?)?.toDouble()
        : null;

    final rawPrefs = json['notification_preferences'];
    final prefs = <String, bool>{
      'blood_requests': true,
      'trip_updates': true,
      'broadcasts': true,
    };
    if (rawPrefs is Map<String, dynamic>) {
      for (final entry in rawPrefs.entries) {
        if (entry.value is bool) {
          prefs[entry.key] = entry.value as bool;
        }
      }
    }

    return UserModel(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      role: (json['role'] ?? 'citizen').toString(),
      isGuest: json['is_guest'] == true,
      deviceId: json['device_id']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      districtId: dId,
      districtCode: dCode,
      districtName: dName,
      preferredLanguage: (json['preferred_language'] ?? 'en').toString(),
      gender: json['gender']?.toString(),
      dateOfBirth: json['date_of_birth']?.toString(),
      isPhoneVerified: json['is_phone_verified'] == true,
      isProfileComplete: json['is_profile_complete'] == true,
      isDonor: isDonorFlag,
      donorProfileId: json['donor_profile_id']?.toString(),
      donorBloodGroup: donorBg,
      isSosBlocked: json['is_sos_blocked'] == true,
      lastKnownLat: lastLat,
      lastKnownLng: lastLng,
      avatarUrl: json['avatar_url']?.toString(),
      notificationPreferences: prefs,
    );
  }
}

class AuthSessionResponse {
  const AuthSessionResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    this.isNewUser = false,
  });

  final String accessToken;
  final String refreshToken;
  final UserModel user;
  final bool isNewUser;

  factory AuthSessionResponse.fromJson(Map<String, dynamic> json) {
    final userRaw = json['user'];
    return AuthSessionResponse(
      accessToken: (json['access'] ?? '').toString(),
      refreshToken: (json['refresh'] ?? '').toString(),
      user: userRaw is Map<String, dynamic>
          ? UserModel.fromJson(userRaw)
          : const UserModel(id: '', fullName: '', role: 'citizen'),
      isNewUser: json['is_new_user'] == true,
    );
  }
}
