import 'dart:async';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/bootstrap.dart';
import 'package:medkerala/core/config/app_config.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/l10n/locale_provider.dart';
import 'package:medkerala/core/network/auth_interceptor.dart';
import 'package:medkerala/core/network/retry_interceptor.dart';
import 'package:medkerala/core/storage/secure_store.dart';
import 'package:package_info_plus/package_info_plus.dart';

class UpgradeRequiredEvent {
  const UpgradeRequiredEvent({this.minSupportedVersion});

  final String? minSupportedVersion;
}

class ApiClient {
  ApiClient({
    required AppConfig config,
    required SecureStore secureStore,
    required String Function() localeCodeGetter,
    Future<String> Function()? appVersionGetter,
    String Function()? platformGetter,
    void Function()? onSessionExpired,
    HttpClientAdapter? httpClientAdapter,
  })  : _localeCodeGetter = localeCodeGetter,
        _appVersionGetter = appVersionGetter ?? _defaultAppVersion,
        _platformGetter = platformGetter ?? _defaultPlatform {
    final baseOptions = BaseOptions(
      baseUrl: config.apiV1BaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: const <String, dynamic>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    _dio = Dio(baseOptions);
    _refreshDio = Dio(baseOptions);

    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
      _refreshDio.httpClientAdapter = httpClientAdapter;
    }

    _dio.interceptors.addAll([
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['Accept-Language'] = _localeCodeGetter();
          options.headers['X-Platform'] = _platformGetter();
          options.headers['X-App-Version'] = await _getCachedAppVersion();
          handler.next(options);
        },
        onError: (err, handler) {
          if (err.response?.statusCode == 426) {
            final appEx = AppException.fromDioException(err);
            final minVer =
                appEx.details['min_supported_version'] as String?;
            _upgradeController.add(
              UpgradeRequiredEvent(minSupportedVersion: minVer),
            );
          }
          handler.next(err);
        },
      ),
      AuthInterceptor(
        secureStore: secureStore,
        refreshDio: _refreshDio,
        retryDio: _dio,
        onSessionExpired: onSessionExpired,
      ),
      RetryInterceptor(dio: _dio),
    ]);
  }

  late final Dio _dio;
  late final Dio _refreshDio;
  final String Function() _localeCodeGetter;
  final Future<String> Function() _appVersionGetter;
  final String Function() _platformGetter;

  String? _cachedAppVersion;
  final StreamController<UpgradeRequiredEvent> _upgradeController =
      StreamController<UpgradeRequiredEvent>.broadcast();

  Dio get dio => _dio;
  Stream<UpgradeRequiredEvent> get upgradeRequiredStream =>
      _upgradeController.stream;

  Future<String> _getCachedAppVersion() async {
    return _cachedAppVersion ??= await _appVersionGetter();
  }

  static Future<String> _defaultAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (_) {
      return '1.0.0+1';
    }
  }

  static String _defaultPlatform() {
    if (kIsWeb) {
      return 'web';
    }
    if (Platform.isIOS) {
      return 'ios';
    }
    return 'android';
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (err) {
      throw AppException.fromDioException(err);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (err) {
      throw AppException.fromDioException(err);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (err) {
      throw AppException.fromDioException(err);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (err) {
      throw AppException.fromDioException(err);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (err) {
      throw AppException.fromDioException(err);
    }
  }

  void dispose() {
    unawaited(_upgradeController.close());
    _dio.close();
    _refreshDio.close();
  }
}

final sessionExpiredCallbackProvider = Provider<void Function()?>((ref) {
  return null;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final secureStore = ref.watch(secureStoreProvider);
  final onSessionExpired = ref.watch(sessionExpiredCallbackProvider);

  final client = ApiClient(
    config: config,
    secureStore: secureStore,
    localeCodeGetter: () => ref.read(localeProvider).languageCode,
    onSessionExpired: onSessionExpired,
  );
  ref.onDispose(client.dispose);
  return client;
});
