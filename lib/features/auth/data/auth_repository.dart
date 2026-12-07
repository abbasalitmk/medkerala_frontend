import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:medkerala/features/auth/data/user_model.dart';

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

  Future<AuthSessionResponse> loginWithFirebaseToken(String idToken) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.authFirebase,
      data: <String, dynamic>{'id_token': idToken},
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

  Future<List<DistrictModel>> fetchDistricts() async {
    final response = await _api.get<dynamic>(Endpoints.districts);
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
    required String relationship,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.meEmergencyContacts,
      data: <String, dynamic>{
        'name': name,
        'phone': phone,
        'relationship': relationship,
      },
    );
    return EmergencyContactModel.fromJson(response.data ?? const {});
  }

  Future<void> deleteEmergencyContact(String id) async {
    await _api.delete<void>(Endpoints.meEmergencyContact(id));
  }

  Future<Map<String, dynamic>> fetchNotificationPreferences() async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.meNotificationPreferences,
    );
    return response.data ?? const <String, dynamic>{};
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
