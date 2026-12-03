import '../core/api_client.dart';
import '../models/login_response.dart';

/// Service untuk endpoint autentikasi Mola Store.
class AuthService {
  AuthService({required this._apiClient});

  final ApiClient _apiClient;

  /// `POST /login` dengan body `email` dan `password`.
  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    final json = await _apiClient.post(
      '/login',
      body: <String, dynamic>{'email': email, 'password': password},
    );
    return LoginResponse.fromApiJson(json);
  }
}