import '../models/login_response.dart';
import '../models/register_response.dart';
import '../services/auth_service.dart';
import 'profile_repository.dart' show TokenStorage;

class AuthRepository {
  AuthRepository({
    required this._service,
    required this._tokenStorage,
  });

  final AuthService _service;
  final TokenStorage _tokenStorage;

  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    final result = await _service.login(email: email.trim(), password: password);
    await _tokenStorage.saveToken(result.token);
    return result;
  }

  Future<RegisterResponse> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) {
    return _service.register(
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
  }
}