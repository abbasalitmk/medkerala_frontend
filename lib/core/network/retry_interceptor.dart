import 'package:dio/dio.dart';

class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dio,
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 400),
  }) : _dio = dio;

  final Dio _dio;
  final int maxRetries;
  final Duration baseDelay;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final method = options.method.toUpperCase();
    final retryCount = (options.extra['retryCount'] as int?) ?? 0;

    final shouldRetry = method == 'GET' &&
        retryCount < maxRetries &&
        _isTransientTimeoutOrConnection(err.type);

    if (!shouldRetry) {
      handler.next(err);
      return;
    }

    final nextAttempt = retryCount + 1;
    await Future<void>.delayed(baseDelay * nextAttempt);

    final nextOptions = options.copyWith(
      extra: <String, dynamic>{
        ...options.extra,
        'retryCount': nextAttempt,
      },
    );

    try {
      final response = await _dio.fetch<dynamic>(nextOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  bool _isTransientTimeoutOrConnection(DioExceptionType type) {
    return type == DioExceptionType.connectionTimeout ||
        type == DioExceptionType.receiveTimeout ||
        type == DioExceptionType.sendTimeout ||
        type == DioExceptionType.connectionError;
  }
}
