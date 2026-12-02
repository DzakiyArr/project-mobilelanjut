import 'dart:typed_data';

import 'package:http_parser/http_parser.dart';

import '../core/api_client.dart';
import '../models/user_profile.dart';

/// Service calling Mola Store Profile REST endpoints.
class ProfileService {
  ProfileService({required this._apiClient});

  static const int maxAvatarBytes = 2 * 1024 * 1024;
  static const List<String> allowedAvatarExt = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  final ApiClient _apiClient;

  Future<void> logout(String token) async {
    await _apiClient.post('/logout', token: token);
  }

  /// `GET /profile` with `api-key` + `Authorization: Bearer {token}`.
  Future<UserProfile> fetchProfile(String token) async {
    final json = await _apiClient.get('/profile', token: token);
    return UserProfile.fromApiJson(json);
  }

  /// `PUT /profile` with partial JSON body and `api-key` + `Authorization`.
  Future<({UserProfile? profile, String message})> updateProfile({
    required String token,
    required UpdateProfileRequest request,
  }) async {
    final json = await _apiClient.put(
      '/profile',
      token: token,
      body: request.toJson(),
    );
    final data = json['data'];
    final hasUser = data is Map<String, dynamic> && data['user'] != null;
    return (
      profile: hasUser ? UserProfile.fromApiJson(json) : null,
      message: (json['message'] as String?) ?? 'Profil berhasil diperbarui.',
    );
  }

  /// Uploads avatar via `POST /profile/avatar` (JPG/JPEG/PNG/WEBP, max 2 MB).
  Future<({UserProfile? profile, String message})> uploadAvatar({
    required String token,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    if (fileBytes.isEmpty) {
      throw const ApiException('File avatar tidak boleh kosong.');
    }
    if (fileBytes.length > maxAvatarBytes) {
      throw const ApiException('Ukuran file avatar maksimal 2 MB.');
    }
    final ext = filename.contains('.')
        ? filename.split('.').last.toLowerCase()
        : '';
    if (!allowedAvatarExt.contains(ext)) {
      throw const ApiException('Format avatar harus JPG, JPEG, PNG, atau WEBP.');
    }

    final mediaType = switch (ext) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      _ => MediaType('image', 'jpeg'),
    };

    final json = await _apiClient.postMultipartFile(
      '/profile/avatar',
      token: token,
      fieldName: 'avatar',
      fileBytes: fileBytes,
      filename: filename,
      contentType: mediaType,
    );
    final data = json['data'];
    final hasUser = data is Map<String, dynamic> && data['user'] != null;
    return (
      profile: hasUser ? UserProfile.fromApiJson(json) : null,
      message: (json['message'] as String?) ?? 'Foto profil berhasil diperbarui.',
    );
  }

  /// `DELETE /profile/avatar`.
  Future<String> deleteAvatar(String token) async {
    final json = await _apiClient.delete('/profile/avatar', token: token);
    return (json['message'] as String?) ?? 'Foto profil berhasil dihapus.';
  }
}
