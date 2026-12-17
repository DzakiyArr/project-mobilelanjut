import '../core/api_client.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.fullName,
    this.gender,
    this.birthDate,
    this.avatar,
    this.address,
    this.city,
    this.province,
    this.postalCode,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? fullName;
  final String? gender;
  final String? birthDate;
  final String? avatar;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;

  String get displayName {
    final full = fullName?.trim();
    if (full != null && full.isNotEmpty) return full;
    return name.trim().isNotEmpty ? name.trim() : email;
  }

  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'MS';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String? get avatarUrl => ApiClient.resolveAssetUrl(avatar);

  String get genderLabel => switch (gender?.toLowerCase()) {
        'male' => 'Laki-laki',
        'female' => 'Perempuan',
        _ => '-',
      };

  String get formattedBirthDate {
    final raw = birthDate?.trim();
    if (raw == null || raw.isEmpty) return '-';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    const months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  static String? _normalizeBirthDate(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final match = RegExp(r'^(\d{4}-\d{2}-\d{2})').firstMatch(trimmed);
    return match != null ? match.group(1) : trimmed;
  }

  factory UserProfile.fromApiJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    final user = data?['user'] as Map<String, dynamic>?;
    if (user == null) {
      throw const FormatException('Data user tidak ditemukan pada respons.');
    }
    final profile = data?['profile'] as Map<String, dynamic>?;

    final rawRole = user['role'];
    if (rawRole is! String || rawRole.trim().isEmpty) {
      throw const FormatException(
        'Role pengguna tidak ditemukan pada respons profil.',
      );
    }

    final rawId = user['id'];
    return UserProfile(
      id: rawId is int ? rawId : int.tryParse('$rawId') ?? 0,
      name: (user['name'] as String?) ?? '',
      email: (user['email'] as String?) ?? '',
      phone: user['phone']?.toString(),
      role: rawRole.trim(),
      fullName: profile?['full_name'] as String?,
      gender: profile?['gender'] as String?,
      birthDate: _normalizeBirthDate(profile?['birth_date'] as String?),
      avatar: (profile?['avatar_url'] as String?) ??
          (profile?['avatar'] as String?),
      address: profile?['address'] as String?,
      city: profile?['city'] as String?,
      province: profile?['province'] as String?,
      postalCode: profile?['postal_code']?.toString(),
    );
  }

  UserProfile copyWith({
    String? name,
    String? phone,
    String? fullName,
    String? gender,
    String? birthDate,
    String? avatar,
    bool clearAvatar = false,
    String? address,
    String? city,
    String? province,
    String? postalCode,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      email: email,
      role: role,
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      avatar: clearAvatar ? null : (avatar ?? this.avatar),
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      postalCode: postalCode ?? this.postalCode,
    );
  }
}

class UpdateProfileRequest {
  const UpdateProfileRequest({
    this.name,
    this.phone,
    this.fullName,
    this.gender,
    this.birthDate,
    this.address,
    this.city,
    this.province,
    this.postalCode,
  });

  final String? name;
  final String? phone;
  final String? fullName;
  final String? gender;
  final String? birthDate;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;

  bool get isEmpty => toJson().isEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (fullName != null) 'full_name': fullName,
        if (gender != null) 'gender': gender,
        if (birthDate != null) 'birth_date': birthDate,
        if (address != null) 'address': address,
        if (city != null) 'city': city,
        if (province != null) 'province': province,
        if (postalCode != null) 'postal_code': postalCode,
      };
}
