import 'dart:typed_data';
import 'package:http_parser/http_parser.dart';
import '../core/api_client.dart';
import '../models/user_profile.dart';

class ProfileService {
  ProfileService(this._apiClient);

  final ApiClient _apiClient;

  static const int maxAvatarBytes = 2 * 1024 * 1024;
  static const List<String> allowedAvatarExt = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  Future<void> logout(String token) async {
    await _apiClient.post('/logout', token: token);
  }

  Future<UserProfile> fetchProfile(String token) async {
    final json = await _apiClient.get('/profile', token: token);
    return UserProfile.fromApiJson(json);
  }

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

  static String? validateAvatarFile(Uint8List fileBytes, String filename) {
    if (fileBytes.isEmpty) {
      return 'File avatar tidak boleh kosong.';
    }
    if (fileBytes.length > maxAvatarBytes) {
      final sizeMb = (fileBytes.length / (1024 * 1024)).toStringAsFixed(2);
      return 'Ukuran file $sizeMb MB melebihi batas maksimal 2 MB.';
    }
    final ext = filename.contains('.')
        ? filename.split('.').last.toLowerCase()
        : '';
    if (!allowedAvatarExt.contains(ext)) {
      return 'Format avatar harus JPG, JPEG, PNG, atau WEBP.';
    }
    return null;
  }

  Future<({UserProfile? profile, String message})> uploadAvatar({
    required String token,
    required Uint8List fileBytes,
    required String filename,
  }) async {
    final validationError = validateAvatarFile(fileBytes, filename);
    if (validationError != null) {
      throw ApiException(validationError);
    }
    final ext = filename.split('.').last.toLowerCase();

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

  Future<String> deleteAvatar(String token) async {
    final json = await _apiClient.delete('/profile/avatar', token: token);
    return (json['message'] as String?) ?? 'Foto profil berhasil dihapus.';
  }
}
