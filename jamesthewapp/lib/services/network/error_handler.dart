import 'package:dio/dio.dart';

import 'api_exception.dart';

class ErrorHandler {
  static ApiException handleError(dynamic error) {
    if (error is! DioException) return ApiException(message: error.toString());

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => NetworkException(
        message: 'Network connection timeout. Please ensure JamesThewAPI is running.',
      ),
      DioExceptionType.connectionError => NetworkException(
        message: 'Cannot reach JamesThewAPI server. Check API connection.',
      ),
      DioExceptionType.cancel => ApiException(message: 'Request was cancelled'),
      DioExceptionType.badResponse => _fromResponse(error.response),
      _ => ApiException(message: 'Unexpected network error occurred'),
    };
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    final code = response?.statusCode;
    final msg = _extractMessage(response?.data);
    return switch (code) {
      400 => BadRequestException(
        message: msg ?? 'Invalid request',
        statusCode: code,
      ),
      401 => UnauthorizedException(
        message: msg ?? 'Please sign in to continue',
        statusCode: code,
      ),
      403 => ForbiddenException(
        message: msg ?? 'Access denied',
        statusCode: code,
      ),
      404 => NotFoundException(
        message: msg ?? 'Resource not found',
        statusCode: code,
      ),
      409 => ApiException(
        message: msg ?? 'Conflict with current state',
        statusCode: code,
      ),
      500 => ServerException(
        message: msg ?? 'Internal server error',
        statusCode: code,
      ),
      _ => ApiException(
        message: msg ?? 'Request failed ($code)',
        statusCode: code,
      ),
    };
  }

  static String? _extractMessage(dynamic data) {
    if (data is! Map<String, dynamic>) return null;

    for (final key in ['message', 'detail', 'title', 'error']) {
      final value = data[key];
      if (value is String && value.isNotEmpty) return value;
    }

    final errors = data['errors'];
    if (errors is Map<String, dynamic>) {
      for (final val in errors.values) {
        if (val is List && val.isNotEmpty) return val.first.toString();
      }
    }
    return null;
  }
}
