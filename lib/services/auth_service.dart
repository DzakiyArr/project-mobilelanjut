import '../core/api_client.dart';
import '../models/login_response.dart';
import '../models/register_response.dart';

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

  /// `POST /register` dengan body `name`, `email`, `phone`, `password`,
  /// dan `password_confirmation`.
  Future<RegisterResponse> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _apiClient.post(
      '/register',
      body: <String, dynamic>{
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    return RegisterResponse.fromApiJson(json);
  }
}