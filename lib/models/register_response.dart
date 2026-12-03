import 'login_response.dart';

class RegisterResponse {
  const RegisterResponse({
    required this.user,
    required this.message,
  });

  final AuthUser user;
  final String message;

  /// Mem-parse respons `POST /register`: `data.user` dan `message`.
  factory RegisterResponse.fromApiJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Respons registrasi tidak valid.');
    }
    final user = data['user'];
    if (user is! Map<String, dynamic>) {
      throw const FormatException(
        'Respons registrasi tidak memuat data pengguna.',
      );
    }
    final message = (json['message'] as String?)?.trim();
    return RegisterResponse(
      user: AuthUser.fromJson(user),
      message: (message != null && message.isNotEmpty)
          ? message
          : 'Registrasi berhasil.',
    );
  }
}
