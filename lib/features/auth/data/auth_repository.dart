import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:medkerala/features/auth/data/user_model.dart';

class AppRemoteConfig {
  const AppRemoteConfig({
    this.supportPhone = '+914712552056',
    this.privacyPolicyUrl = 'https://medkerala.abbasali.cloud/privacy',
    this.termsUrl = 'https://medkerala.abbasali.cloud/terms',
    this.firstAidContentVersion = 1,
    this.ambulanceNumber = '108',
    this.emergencyNumber = '112',
  });

  final String supportPhone;
  final String privacyPolicyUrl;
  final String termsUrl;
  final int firstAidContentVersion;
  final String ambulanceNumber;
  final String emergencyNumber;

  factory AppRemoteConfig.fromJson(Map<String, dynamic> json) {
    final nums = json['emergency_numbers'];
    return AppRemoteConfig(
      supportPhone: (json['support_phone'] ?? '+914712552056').toString(),
      privacyPolicyUrl:
          (json['privacy_policy_url'] ?? 'https://medkerala.abbasali.cloud/privacy')
              .toString(),
      termsUrl:
          (json['terms_url'] ?? 'https://medkerala.abbasali.cloud/terms')
              .toString(),
      firstAidContentVersion:
          (json['first_aid_content_version'] as num?)?.toInt() ?? 1,
      ambulanceNumber: nums is Map<String, dynamic>
          ? (nums['ambulance'] ?? '108').toString()
          : '108',
      emergencyNumber: nums is Map<String, dynamic>
          ? (nums['emergency'] ?? '112').toString()
          : '112',
    );
  }
}

class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required SecureStore secureStore,
  })  : _api = apiClient,
        _secureStore = secureStore;

  final ApiClient _api;
  final SecureStore _secureStore;

  Future<AuthSessionResponse> ensureGuestSession({
    required String deviceId,
    String? firebaseUid,
    String? fcmToken,
    String platform = 'android',
    String? deviceModel,
    double? lat,
    double? lng,
    String? preferredLanguage,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.authGuest,
      options: Options(extra: const <String, dynamic>{'skipAuth': true}),
      data: <String, dynamic>{
        'device_id': deviceId,
        'platform': platform,
        if (firebaseUid != null && firebaseUid.isNotEmpty)
          'firebase_uid': firebaseUid,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
        if (deviceModel != null && deviceModel.isNotEmpty)
          'device_model': deviceModel,
        if (lat != null && lng != null)
          'location': <String, double>{'lat': lat, 'lng': lng},
        if (preferredLanguage != null && preferredLanguage.isNotEmpty)
          'preferred_language': preferredLanguage,
      },
    );
    final session = AuthSessionResponse.fromJson(response.data ?? const {});
    await _secureStore.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  Future<AuthSessionResponse> loginWithPassword({
    required String identifier,
    required String password,
    String? deviceId,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.authLogin,
      options: Options(extra: const <String, dynamic>{'skipAuth': true}),
      data: <String, dynamic>{
        'identifier': identifier.trim(),
        'password': password,
        if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
      },
    );
    final session = AuthSessionResponse.fromJson(response.data ?? const {});
    await _secureStore.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  Future<AuthSessionResponse> registerUser({
    required String fullName,
    required String phone,
    required String password,
    String? email,
    String? districtCode,
    String? preferredLanguage,
    String? deviceId,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.authRegister,
      options: Options(extra: const <String, dynamic>{'skipAuth': true}),
      data: <String, dynamic>{
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'password': password,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (districtCode != null && districtCode.isNotEmpty)
          'district_code': districtCode,
        if (preferredLanguage != null && preferredLanguage.isNotEmpty)
          'preferred_language': preferredLanguage,
        if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
      },
    );
    final session = AuthSessionResponse.fromJson(response.data ?? const {});
    await _secureStore.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  Future<AuthSessionResponse> loginWithFirebaseToken(
    String idToken, {
    String? deviceId,
    String? fcmToken,
    String? fullName,
    String? phone,
    String? preferredLanguage,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.authFirebase,
      options: Options(extra: const <String, dynamic>{'skipAuth': true}),
      data: <String, dynamic>{
        'id_token': idToken,
        if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
        if (fullName != null && fullName.trim().isNotEmpty)
          'full_name': fullName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (preferredLanguage != null && preferredLanguage.isNotEmpty)
          'preferred_language': preferredLanguage,
      },
    );
    final session = AuthSessionResponse.fromJson(response.data ?? const {});
    await _secureStore.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  Future<void> requestDevOtp(String phone) async {
    await _api.post<Map<String, dynamic>>(
      Endpoints.authDevOtpRequest,
      data: <String, dynamic>{'phone': phone},
    );
  }

  Future<AuthSessionResponse> verifyDevOtp({
    required String phone,
    required String otp,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.authDevOtpVerify,
      data: <String, dynamic>{'phone': phone, 'otp': otp},
    );
    final session = AuthSessionResponse.fromJson(response.data ?? const {});
    await _secureStore.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  Future<UserModel> fetchMe() async {
    final response = await _api.get<Map<String, dynamic>>(Endpoints.me);
    return UserModel.fromJson(response.data ?? const {});
  }

  Future<UserModel> updateMe(Map<String, dynamic> payload) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.me,
      data: payload,
    );
    return UserModel.fromJson(response.data ?? const {});
  }

  Future<void> deleteAccount() async {
    await _api.delete<void>(Endpoints.me);
    await _secureStore.clearTokens();
  }

  Future<void> logout() async {
    try {
      final refresh = await _secureStore.getRefreshToken();
      if (refresh != null && refresh.isNotEmpty) {
        await _api.post<void>(
          Endpoints.authLogout,
          data: <String, dynamic>{'refresh': refresh},
        );
      }
    } finally {
      await _secureStore.clearTokens();
    }
  }

  Future<AppRemoteConfig> fetchAppConfig() async {
    try {
      final response =
          await _api.get<Map<String, dynamic>>(Endpoints.appConfig);
      return AppRemoteConfig.fromJson(response.data ?? const {});
    } catch (_) {
      return const AppRemoteConfig();
    }
  }

  Future<Map<String, dynamic>?> reverseGeocode({
    required double lat,
    required double lng,
  }) async {
    try {
      final response = await _api.get<Map<String, dynamic>>(
        Endpoints.reverseGeocode,
        queryParameters: <String, dynamic>{'lat': lat, 'lng': lng},
      );
      return response.data;
    } catch (_) {
      return null;
    }
  }

  Future<List<DistrictModel>> fetchDistricts({double? lat, double? lng}) async {
    final response = await _api.get<dynamic>(
      Endpoints.districts,
      queryParameters: (lat != null && lng != null)
          ? <String, dynamic>{'lat': lat, 'lng': lng}
          : null,
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(DistrictModel.fromJson)
        .toList();
  }

  Future<List<EmergencyContactModel>> fetchEmergencyContacts() async {
    final response = await _api.get<dynamic>(Endpoints.meEmergencyContacts);
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(EmergencyContactModel.fromJson)
        .toList();
  }

  Future<EmergencyContactModel> addEmergencyContact({
    required String name,
    required String phone,
    required String relation,
    bool isPrimary = false,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.meEmergencyContacts,
      data: <String, dynamic>{
        'name': name.trim(),
        'phone': phone.trim(),
        'relation': relation,
        'is_primary': isPrimary,
      },
    );
    return EmergencyContactModel.fromJson(response.data ?? const {});
  }

  Future<EmergencyContactModel> updateEmergencyContact({
    required String id,
    required String name,
    required String phone,
    required String relation,
    bool isPrimary = false,
  }) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.meEmergencyContact(id),
      data: <String, dynamic>{
        'name': name.trim(),
        'phone': phone.trim(),
        'relation': relation,
        'is_primary': isPrimary,
      },
    );
    return EmergencyContactModel.fromJson(response.data ?? const {});
  }

  Future<void> deleteEmergencyContact(String id) async {
    await _api.delete<void>(Endpoints.meEmergencyContact(id));
  }

  /// Backend returns `notification_preferences` on `GET /me/` (GET on
  /// `/me/notification-preferences/` returns 405).
  Future<Map<String, bool>> fetchNotificationPreferences() async {
    final user = await fetchMe();
    return user.notificationPreferences;
  }

  Future<Map<String, dynamic>> updateNotificationPreferences(
    Map<String, dynamic> data,
  ) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.meNotificationPreferences,
      data: data,
    );
    return response.data ?? const <String, dynamic>{};
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    secureStore: ref.watch(secureStoreProvider),
  );
});
