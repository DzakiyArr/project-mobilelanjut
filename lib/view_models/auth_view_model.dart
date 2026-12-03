import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/login_response.dart';
import '../repositories/auth_repository.dart';

/// ViewModel untuk Login (`POST /login`).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this._repository});

  final AuthRepository _repository;

  AuthUser? _user;
  AuthUser? get user => _user;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Map<String, String> _fieldErrors = const <String, String>{};
  String? fieldError(String field) => _fieldErrors[field];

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
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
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
}