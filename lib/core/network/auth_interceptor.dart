import 'dart:async';

import 'package:dio/dio.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/storage/secure_store.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required SecureStore secureStore,
    required Dio refreshDio,
    required Dio retryDio,
    void Function()? onSessionExpired,
  })  : _secureStore = secureStore,
        _refreshDio = refreshDio,
        _retryDio = retryDio,
        _onSessionExpired = onSessionExpired;

  final SecureStore _secureStore;
  final Dio _refreshDio;
  final Dio _retryDio;
  final void Function()? _onSessionExpired;

  Completer<String?>? _refreshCompleter;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAuth'] == true) {
      handler.next(options);
      return;
    }

    final accessToken = await _secureStore.getAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final requestOptions = err.requestOptions;

    final isRefreshCall =
        requestOptions.path.contains(Endpoints.authTokenRefresh);
    final alreadyRetried = requestOptions.extra['authRetried'] == true;
    final skipAuth = requestOptions.extra['skipAuth'] == true;

    if (statusCode != 401 || isRefreshCall || alreadyRetried || skipAuth) {
      handler.next(err);
      return;
    }

    final errorCode = _extractErrorCode(err.response?.data);
    if (errorCode != null &&
        errorCode != 'TOKEN_INVALID' &&
        errorCode != 'NOT_AUTHENTICATED') {
      handler.next(err);
      return;
    }

    final newAccessToken = await _refreshTokenSingleFlight();
    if (newAccessToken == null || newAccessToken.isEmpty) {
      handler.next(err);
      return;
    }

    final retryOptions = requestOptions.copyWith(
      headers: <String, dynamic>{
        ...requestOptions.headers,
        'Authorization': 'Bearer $newAccessToken',
      },
      extra: <String, dynamic>{
        ...requestOptions.extra,
        'authRetried': true,
      },
    );

    try {
      final response = await _retryDio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  Future<String?> _refreshTokenSingleFlight() async {
    final existing = _refreshCompleter;
    if (existing != null) {
      return existing.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _secureStore.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _handleRefreshFailure();
        completer.complete(null);
        return null;
      }

      final response = await _refreshDio.post<Map<String, dynamic>>(
        Endpoints.authTokenRefresh,
        data: <String, dynamic>{'refresh': refreshToken},
        options: Options(extra: const <String, dynamic>{'skipAuth': true}),
      );

      final body = response.data;
      final newAccess = body?['access'] as String?;
      final newRefresh = (body?['refresh'] as String?) ?? refreshToken;

      if (newAccess == null || newAccess.isEmpty) {
        await _handleRefreshFailure();
        completer.complete(null);
        return null;
      }

      await _secureStore.saveTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
      completer.complete(newAccess);
      return newAccess;
    } catch (_) {
      await _handleRefreshFailure();
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _handleRefreshFailure() async {
    await _secureStore.clearTokens();
    _onSessionExpired?.call();
  }

  String? _extractErrorCode(dynamic data) {
    if (data is Map<String, dynamic>) {
      final errorObj = data['error'];
      if (errorObj is Map<String, dynamic>) {
        return errorObj['code'] as String?;
      }
    }
    return null;
  }
}
