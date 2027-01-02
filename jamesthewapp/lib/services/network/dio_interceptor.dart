import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppInterceptor extends Interceptor {
  static const accessTokenKey = 'auth_token';
  static const refreshTokenKey = 'refresh_token';

  final _secureStorage = const FlutterSecureStorage();
  final String Function()? languageProvider;
  final int? Function()? devUserIdProvider;

  AppInterceptor({this.languageProvider, this.devUserIdProvider});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    String? token;
    try {
      token = await _secureStorage.read(key: accessTokenKey);
    } catch (_) {}

    final hasBearer = token != null && token.isNotEmpty;
    if (hasBearer) {
      options.headers['Authorization'] = 'Bearer $token';
      options.headers.remove('X-Dev-User-Id');
    } else {
      options.headers.remove('Authorization');
      final devUserId = devUserIdProvider?.call();
      if (devUserId != null) {
        options.headers['X-Dev-User-Id'] = '$devUserId';
      } else {
        options.headers.remove('X-Dev-User-Id');
      }
    }

    options.headers['Accept-Language'] = languageProvider?.call() ?? 'en';
    options.headers['Accept'] = 'application/json';
    if (options.data is! FormData) {
      options.headers['Content-Type'] = 'application/json';
    }

    super.onRequest(options, handler);
  }
}
