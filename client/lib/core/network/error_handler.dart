import 'package:dio/dio.dart';
import 'api_exception.dart';

class ErrorHandler {
  static ApiException handleError(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return NetworkException(message: 'Network connection timeout');
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          final message = _getErrorMessage(error.response?.data);

          switch (statusCode) {
            case 400:
              return BadRequestException(message: message ?? 'Invalid request', statusCode: statusCode);
            case 401:
              return UnauthorizedException(message: message ?? 'Session expired', statusCode: statusCode);
            case 403:
              return ForbiddenException(message: message ?? 'Access denied', statusCode: statusCode);
            case 404:
              return NotFoundException(message: message ?? 'Resource not found', statusCode: statusCode);
            case 500:
              return ServerException(message: message ?? 'Internal server error', statusCode: statusCode);
            default:
              return ApiException(
                message: message ?? 'An unknown error occurred',
                statusCode: statusCode,
              );
          }
        case DioExceptionType.cancel:
          return ApiException(message: 'Request was cancelled');
        case DioExceptionType.connectionError:
          return NetworkException(message: 'No internet connection');
        case DioExceptionType.unknown:
          return ApiException(message: 'Unknown error occurred');
        default:
          return ApiException(message: 'An unexpected error occurred');
      }
    } else {
      return ApiException(message: error.toString());
    }
  }

  static String? _getErrorMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      // Customize based on your backend response structure
      return data['message'] ?? data['error'];
    }
    return null;
  }
}
