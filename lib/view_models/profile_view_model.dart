import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';

/// ViewModel for Profile (`GET /profile`) and Edit Profile (`PUT /profile`).
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({required this._repository});

  final ProfileRepository _repository;

  UserProfile? _profile;
  UserProfile? get profile => _profile;

  bool get isAdmin => (_profile?.role ?? '').trim().toLowerCase() == 'admin';

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  bool _isUnauthorized = false;
  bool get isUnauthorized => _isUnauthorized;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _successMessage;
  String? get successMessage => _successMessage;

  int _avatarVersion = 0;
  int get avatarVersion => _avatarVersion;

  Map<String, String> _fieldErrors = const <String, String>{};
  String? fieldError(String field) => _fieldErrors[field];

  Future<void> loadProfile() async {
    _isLoading = true;
    _isUnauthorized = false;
    _errorMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();

    try {
      _profile = await _repository.getProfile();
    } on ApiException catch (e) {
      _isUnauthorized = e.isUnauthorized;
      _errorMessage = e.message;
    } on FormatException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat profil.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Builds a partial [UpdateProfileRequest] containing only changed fields.
  UpdateProfileRequest buildPartialRequest({
    required String name,
    required String phone,
    required String fullName,
    required String? gender,
    required String birthDate,
    required String address,
    required String city,
    required String province,
    required String postalCode,
  }) {
    final current = _profile;
    String? diff(String next, String? prev) {
      final n = next.trim();
      final p = (prev ?? '').trim();
      if (current == null) return n.isEmpty ? null : n;
      return n == p ? null : n;
    }

    String? diffGender() {
      final n = gender?.trim();
      if (n == null || n.isEmpty) return null;
      if (current != null && n == current.gender?.trim()) return null;
      return n;
    }

    return UpdateProfileRequest(
      name: diff(name, current?.name),
      phone: diff(phone, current?.phone),
      fullName: diff(fullName, current?.fullName),
      gender: diffGender(),
      birthDate: diff(birthDate, current?.birthDate),
      address: diff(address, current?.address),
      city: diff(city, current?.city),
      province: diff(province, current?.province),
      postalCode: diff(postalCode, current?.postalCode),
    );
  }

  Future<bool> updateProfile(UpdateProfileRequest request) async {
    if (request.isEmpty) {
      _successMessage = 'Tidak ada perubahan untuk disimpan.';
      _errorMessage = null;
      _fieldErrors = const <String, String>{};
      notifyListeners();
      return true;
    }

    _isSaving = true;
    _isUnauthorized = false;
    _errorMessage = null;
    _successMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();

    try {
      final result = await _repository.updateProfile(request);
      _profile = result.profile;
      _avatarVersion++;
      _successMessage = result.message;
      return true;
    } on ApiException catch (e) {
      _isUnauthorized = e.isUnauthorized;
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan perubahan profil.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Uploads profile avatar (`POST /profile/avatar`).
  Future<bool> uploadAvatar(Uint8List bytes, String filename) async {
    _isSaving = true;
    _isUnauthorized = false;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
    try {
      final result = await _repository.uploadAvatar(
        fileBytes: bytes,
        filename: filename,
      );
      _profile = result.profile;
      _avatarVersion++;
      _successMessage = result.message;
      return true;
    } on ApiException catch (e) {
      _isUnauthorized = e.isUnauthorized;
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengunggah foto profil.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Deletes profile avatar (`DELETE /profile/avatar`).
  Future<bool> deleteAvatar() async {
    _isSaving = true;
    _isUnauthorized = false;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
    try {
      _successMessage = await _repository.deleteAvatar();
      _profile = _profile?.copyWith(clearAvatar: true);
      _avatarVersion++;
      return true;
    } on ApiException catch (e) {
      _isUnauthorized = e.isUnauthorized;
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menghapus foto profil.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> setToken(String token) async {
    await _repository.saveToken(token);
    await loadProfile();
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.logout();
    } catch (_) {
      await _repository.clearToken();
    } finally {
      _profile = null;
      _isLoading = false;
      _isSaving = false;
      _isUnauthorized = true;
      _errorMessage = 'Anda telah logout. Masukkan token atau login kembali.';
      _successMessage = null;
      _fieldErrors = const <String, String>{};
      notifyListeners();
    }
  }

  void clearFeedback({bool notify = true}) {
    _errorMessage = null;
    _successMessage = null;
    _fieldErrors = const <String, String>{};
    if (notify) notifyListeners();
  }

  void reset() {
    _profile = null;
    _isLoading = false;
    _isSaving = false;
    _isUnauthorized = false;
    _errorMessage = null;
    _successMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();
  }
}
