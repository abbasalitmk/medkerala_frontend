import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

class AppException extends Equatable implements Exception {
  const AppException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details = const <String, dynamic>{},
  });

  final String code;
  final String message;
  final int? statusCode;
  final Map<String, dynamic> details;

  bool get isNetworkError => code == 'NETWORK_ERROR';
  bool get isUpgradeRequired => code == 'UPGRADE_REQUIRED' || statusCode == 426;
  bool get isUnauthorized => statusCode == 401;

  factory AppException.fromDioException(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final errorBody = data['error'];
      if (errorBody is Map<String, dynamic>) {
        final code = (errorBody['code'] as String?) ??
            _defaultCodeForStatus(statusCode);
        final message =
            (errorBody['message'] as String?) ?? 'Request failed.';
        final rawDetails = errorBody['details'];
        final details = rawDetails is Map<String, dynamic>
            ? rawDetails
            : <String, dynamic>{};

        return AppException(
          code: code,
          message: message,
          statusCode: statusCode,
          details: details,
        );
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return AppException(
          code: 'NETWORK_ERROR',
          message: error.message ?? 'Network connection error.',
          statusCode: statusCode,
        );
      case DioExceptionType.badResponse:
        return AppException(
          code: _defaultCodeForStatus(statusCode),
          message: error.message ?? 'Server returned an error.',
          statusCode: statusCode,
        );
      case DioExceptionType.cancel:
        return const AppException(
          code: 'REQUEST_CANCELLED',
          message: 'Request was cancelled.',
        );
      case DioExceptionType.transformTimeout:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        if (error.error is AppException) {
          return error.error! as AppException;
        }
        return AppException(
          code: 'NETWORK_ERROR',
          message: error.message ?? 'Unexpected network error.',
          statusCode: statusCode,
        );
    }
  }

  static String _defaultCodeForStatus(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'VALIDATION_ERROR';
      case 401:
        return 'NOT_AUTHENTICATED';
      case 403:
        return 'PERMISSION_DENIED';
      case 404:
        return 'NOT_FOUND';
      case 409:
        return 'CONFLICT';
      case 426:
        return 'UPGRADE_REQUIRED';
      case 429:
        return 'THROTTLED';
      case 503:
        return 'SERVICE_UNAVAILABLE';
      default:
        return (statusCode != null && statusCode >= 500)
            ? 'SERVER_ERROR'
            : 'UNKNOWN_ERROR';
    }
  }

  @override
  List<Object?> get props => [code, message, statusCode, details];
}
