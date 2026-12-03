import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';

/// Persists the Sanctum Bearer token across sessions.
abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();
}

class SharedPrefsTokenStorage implements TokenStorage {
  static const String _key = 'mola_store_token';

  @override
  Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_key);
    return (token != null && token.trim().isNotEmpty) ? token.trim() : null;
  }

  @override
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, token.trim());
  }

  @override
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

/// Repository coordinating token storage and profile API operations.
class ProfileRepository {
  ProfileRepository({
    required this._service,
    required this._tokenStorage,
  });

  final ProfileService _service;
  final TokenStorage _tokenStorage;

  Future<String?> getSavedToken() => _tokenStorage.readToken();

  Future<void> saveToken(String token) async {
    final cleaned =
        token.replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '').trim();
    await _tokenStorage.saveToken(cleaned);
  }

  Future<void> clearToken() => _tokenStorage.clearToken();

  Future<void> logout() async {
    final token = await _tokenStorage.readToken();
    try {
      if (token != null && token.isNotEmpty) {
        await _service.logout(token);
      }
    } finally {
      await _tokenStorage.clearToken();
    }
  }

  Future<String> _requireToken() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Token belum tersedia. Silakan login terlebih dahulu.',
        statusCode: 401,
      );
    }
    return token;
  }

  Future<UserProfile> getProfile() async {
    final token = await _requireToken();
    return _service.fetchProfile(token);
  }

  Future<({UserProfile profile, String message})> updateProfile(
    UpdateProfileRequest request,
  ) async {
    final token = await _requireToken();
    final result = await _service.updateProfile(token: token, request: request);
    final profile = result.profile ?? await _service.fetchProfile(token);
    return (profile: profile, message: result.message);
  }

  /// Uploads profile avatar (`POST /profile/avatar`).
  Future<({UserProfile profile, String message})> uploadAvatar({
    required Uint8List fileBytes,
    required String filename,
  }) async {
    final token = await _requireToken();
    final result = await _service.uploadAvatar(
      token: token,
      fileBytes: fileBytes,
      filename: filename,
    );
    final profile = result.profile ?? await _service.fetchProfile(token);
    return (profile: profile, message: result.message);
  }

  /// Deletes profile avatar (`DELETE /profile/avatar`).
  Future<String> deleteAvatar() async {
    final token = await _requireToken();
    return _service.deleteAvatar(token);
  }
}
