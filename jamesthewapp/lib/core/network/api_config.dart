class ApiConfig {
  // Change base URL depending on the environment (Dev/Prod)
  // If using Android emulator, localhost is 10.0.2.2
  static const String baseUrl = 'http://10.0.2.2:3000/api';

  static const int receiveTimeout = 15000;
  static const int connectionTimeout = 15000;
}
