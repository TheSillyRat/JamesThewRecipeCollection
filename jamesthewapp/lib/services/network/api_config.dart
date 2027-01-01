import 'package:flutter/foundation.dart';

class ApiConfig {
  static const _envApiUrl = String.fromEnvironment('API_BASE_URL');
  static const _envMediaUrl = String.fromEnvironment('MEDIA_BASE_URL');

  static const int connectionTimeout = 15000;
  static const int receiveTimeout = 15000;

  static String get hostOrigin {
    if (_envMediaUrl.isNotEmpty) return _envMediaUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5172';
    }
    return 'http://localhost:5172';
  }

  static String get baseUrl =>
      _envApiUrl.isNotEmpty ? _envApiUrl : '$hostOrigin/api/v1';

  static String? resolveMediaUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://'))
      return trimmed;
    return trimmed.startsWith('/')
        ? '$hostOrigin$trimmed'
        : '$hostOrigin/$trimmed';
  }
}
