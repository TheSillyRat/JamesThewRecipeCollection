import '../../../services/network/base_client.dart';

class AuthApiResponse {
  final String accessToken;
  final String refreshToken;
  final Map<String, dynamic> user;

  const AuthApiResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  factory AuthApiResponse.fromJson(Map<String, dynamic> json) => AuthApiResponse(
        accessToken: json['accessToken'] as String? ?? '',
        refreshToken: json['refreshToken'] as String? ?? '',
        user: Map<String, dynamic>.from(json['user'] as Map? ?? {}),
      );
}

class AuthApiService {
  final BaseClient _client;
  AuthApiService(this._client);

  Future<AuthApiResponse> register({
    required String fullName,
    required String email,
    required String password,
    String preferredLang = 'en',
  }) async {
    final raw = await _client.post(
      '/auth/register',
      data: {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
        'preferredLang': preferredLang,
        'deviceInfo': 'Flutter App',
      },
    );
    return AuthApiResponse.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<AuthApiResponse> login({
    required String email,
    required String password,
  }) async {
    final raw = await _client.post(
      '/auth/login',
      data: {
        'email': email.trim(),
        'password': password,
        'deviceInfo': 'Flutter App',
      },
    );
    return AuthApiResponse.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<AuthApiResponse> refresh(String refreshToken) async {
    final raw = await _client.post(
      '/auth/refresh',
      data: {
        'refreshToken': refreshToken,
        'deviceInfo': 'Flutter App',
      },
    );
    return AuthApiResponse.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> logout(String? refreshToken) async {
    await _client.post(
      '/auth/logout',
      data: {'refreshToken': refreshToken},
    );
  }

  Future<Map<String, dynamic>> me() async {
    final raw = await _client.get('/auth/me');
    return Map<String, dynamic>.from(raw as Map);
  }
}
