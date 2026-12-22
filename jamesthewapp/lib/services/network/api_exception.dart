class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException({required this.message, this.statusCode});

  @override
  String toString() {
    return message;
  }
}

class BadRequestException extends ApiException {
  BadRequestException({String message = 'Invalid request', int? statusCode})
    : super(message: message, statusCode: statusCode);
}

class UnauthorizedException extends ApiException {
  UnauthorizedException({String message = 'Unauthorized access or session expired', int? statusCode})
    : super(message: message, statusCode: statusCode);
}

class ForbiddenException extends ApiException {
  ForbiddenException({String message = 'Access denied', int? statusCode})
    : super(message: message, statusCode: statusCode);
}

class NotFoundException extends ApiException {
  NotFoundException({String message = 'Resource not found', int? statusCode})
    : super(message: message, statusCode: statusCode);
}

class ServerException extends ApiException {
  ServerException({String message = 'Internal server error', int? statusCode})
    : super(message: message, statusCode: statusCode);
}

class NetworkException extends ApiException {
  NetworkException({String message = 'No internet connection'})
    : super(message: message);
}
