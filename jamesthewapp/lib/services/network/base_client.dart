import 'package:dio/dio.dart';

import 'api_config.dart';
import 'dio_interceptor.dart';
import 'error_handler.dart';

class BaseClient {
  late final Dio _dio;

  BaseClient({
    String Function()? languageProvider,
    int? Function()? devUserIdProvider,
  }) {
    _dio =
        Dio(
            BaseOptions(
              baseUrl: ApiConfig.baseUrl,
              connectTimeout: const Duration(
                milliseconds: ApiConfig.connectionTimeout,
              ),
              receiveTimeout: const Duration(
                milliseconds: ApiConfig.receiveTimeout,
              ),
            ),
          )
          ..interceptors.add(
            AppInterceptor(
              languageProvider: languageProvider,
              devUserIdProvider: devUserIdProvider,
            ),
          );
  }

  Future<dynamic> _request(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } catch (e) {
      throw ErrorHandler.handleError(e);
    }
  }

  Future<dynamic> get(String url, {Map<String, dynamic>? queryParameters}) =>
      _request(() => _dio.get(url, queryParameters: queryParameters));

  Future<dynamic> post(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) => _request(
    () => _dio.post(url, data: data, queryParameters: queryParameters),
  );

  Future<dynamic> put(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) => _request(
    () => _dio.put(url, data: data, queryParameters: queryParameters),
  );

  Future<dynamic> patch(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) => _request(
    () => _dio.patch(url, data: data, queryParameters: queryParameters),
  );

  Future<dynamic> delete(
    String url, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) => _request(
    () => _dio.delete(url, data: data, queryParameters: queryParameters),
  );

  Future<dynamic> postMultipart(
    String url, {
    required FormData formData,
    Map<String, dynamic>? queryParameters,
  }) => _request(
    () => _dio.post(
      url,
      data: formData,
      queryParameters: queryParameters,
      options: Options(contentType: 'multipart/form-data'),
    ),
  );
}
