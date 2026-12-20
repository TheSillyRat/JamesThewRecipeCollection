import 'package:dio/dio.dart';
import 'api_config.dart';
import 'dio_interceptor.dart';
import 'error_handler.dart';

class BaseClient {
  late Dio _dio;

  BaseClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(milliseconds: ApiConfig.connectionTimeout),
        receiveTimeout: const Duration(milliseconds: ApiConfig.receiveTimeout),
      ),
    );

    // Add interceptor to handle tokens, headers...
    _dio.interceptors.add(AppInterceptor());

    // Add LogInterceptor to log API calls when debugging
    _dio.interceptors.add(LogInterceptor(
      request: true,
      requestHeader: true,
      requestBody: true,
      responseHeader: true,
      responseBody: true,
      error: true,
    ));
  }

  /// Execute GET API request
  Future<dynamic> get(String url, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.get(url, queryParameters: queryParameters);
      return response.data;
    } catch (e) {
      throw ErrorHandler.handleError(e);
    }
  }

  /// Execute POST API request
  Future<dynamic> post(String url, {dynamic data, Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.post(url, data: data, queryParameters: queryParameters);
      return response.data;
    } catch (e) {
      throw ErrorHandler.handleError(e);
    }
  }

  /// Execute PUT API request
  Future<dynamic> put(String url, {dynamic data, Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.put(url, data: data, queryParameters: queryParameters);
      return response.data;
    } catch (e) {
      throw ErrorHandler.handleError(e);
    }
  }

  /// Execute DELETE API request
  Future<dynamic> delete(String url, {dynamic data, Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.delete(url, data: data, queryParameters: queryParameters);
      return response.data;
    } catch (e) {
      throw ErrorHandler.handleError(e);
    }
  }
}
