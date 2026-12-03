class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.role,
  });

  final int id;
  final String name;
  final String email;
  final String? role;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: json['role'] as String?,
      );
}

class LoginResponse {
  const LoginResponse({
    required this.user,
    required this.token,
    required this.message,
  });

  final AuthUser user;
  final String token;
  final String message;

  /// Mem-parse respons `POST /login`: `data.user` dan `data.token`.
  factory LoginResponse.fromApiJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Respons login tidak valid.');
    }
    final user = data['user'];
    final token = data['token'];
    if (user is! Map<String, dynamic> || token is! String || token.isEmpty) {
      throw const FormatException(
        'Respons login tidak memuat data pengguna atau token.',
      );
    }
    return LoginResponse(
      user: AuthUser.fromJson(user),
      token: token,
      message: (json['message'] as String?) ?? 'Login berhasil.',
    );
  }
}