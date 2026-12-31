import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppInterceptor extends Interceptor {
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
      token = await _secureStorage.read(key: 'auth_token');
    } catch (_) {}

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    final devUserId = devUserIdProvider?.call();
    if (devUserId != null) {
      options.headers['X-Dev-User-Id'] = '$devUserId';
    } else {
      options.headers.remove('X-Dev-User-Id');
    }

    options.headers['Accept-Language'] = languageProvider?.call() ?? 'en';
    options.headers['Accept'] = 'application/json';
    if (options.data is! FormData) {
      options.headers['Content-Type'] = 'application/json';
    }

    super.onRequest(options, handler);
  }
}
