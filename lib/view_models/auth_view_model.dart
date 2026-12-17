import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/login_response.dart';
import '../models/register_response.dart';
import '../repositories/auth_repository.dart';
import '../models/user_profile.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this._repository});

  final AuthRepository _repository;

  AuthUser? _user;
  AuthUser? get user => _user;

  bool get isAdmin => (_user?.role ?? '').trim().toLowerCase() == 'admin';

  void restoreUserFromProfile(UserProfile profile) {
    _user = AuthUser(
      id: profile.id,
      name: profile.name,
      email: profile.email,
      role: profile.role,
    );

    notifyListeners();
  }
  
  void clearUser({bool notify = false}) {
    _user = null;
    if (notify) notifyListeners();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Map<String, String> _fieldErrors = const <String, String>{};
  String? fieldError(String field) => _fieldErrors[field];

  void clearFeedback({bool notify = true}) {
    _errorMessage = null;
    _fieldErrors = const <String, String>{};
    if (notify) notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();

    try {
      final result = await _repository.login(email: email, password: password);
      _user = result.user;
      return true;
    } on ApiException catch (e) {
      final isCredentialError = e.isUnauthorized ||
          (e.statusCode == 422 &&
              (e.fieldErrors.containsKey('email') ||
                  e.fieldErrors.containsKey('password')));

      if (isCredentialError) {
        final message = e.fieldErrors['email'] ??
            e.fieldErrors['password'] ??
            'Email atau password tidak sesuai.';

        _errorMessage = null;

        _fieldErrors = {
          'email': message,
          'password': message,
        };
      } else {
        _errorMessage = e.message;
        _fieldErrors = e.fieldErrors;
      }

      return false;
    } on FormatException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal login. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<RegisterResponse?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();

    try {
      final result = await _repository.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      _user = result.user;
      return result;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return null;
    } on FormatException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal registrasi. Silakan coba lagi.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}