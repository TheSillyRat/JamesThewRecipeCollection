class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException({required this.message, this.statusCode});

  @override
  String toString() => message;
}

class BadRequestException extends ApiException {
  BadRequestException({super.message = 'Invalid request', super.statusCode});
}

class UnauthorizedException extends ApiException {
  UnauthorizedException({
    super.message = 'Unauthorized access or session expired',
    super.statusCode,
  });
}

class ForbiddenException extends ApiException {
  ForbiddenException({super.message = 'Access denied', super.statusCode});
}

class NotFoundException extends ApiException {
  NotFoundException({super.message = 'Resource not found', super.statusCode});
}

class ServerException extends ApiException {
  ServerException({super.message = 'Internal server error', super.statusCode});
}

class NetworkException extends ApiException {
  NetworkException({super.message = 'No internet connection'});
}
