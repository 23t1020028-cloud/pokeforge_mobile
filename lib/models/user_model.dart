/// Model tài khoản người dùng (tương thích DummyJSON /auth/login & /auth/me
/// kèm thông tin hồ sơ Trainer cục bộ).
class UserModel {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String? avatarUrl;
  final String? accessToken;
  final String trainerTitle;
  final String favoriteType;
  final String bio;
  final String createdAtIso;
  final bool isLocalAccount;

  const UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.avatarUrl,
    this.accessToken,
    this.trainerTitle = 'Competitive Doubles Trainer',
    this.favoriteType = 'dragon',
    this.bio = 'Xây dựng đội hình tối ưu cùng PokéForge.',
    required this.createdAtIso,
    this.isLocalAccount = false,
  });

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isEmpty ? username : combined;
  }

  String get initials {
    final parts = fullName.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? avatarUrl,
    String? accessToken,
    String? trainerTitle,
    String? favoriteType,
    String? bio,
  }) {
    return UserModel(
      id: id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      accessToken: accessToken ?? this.accessToken,
      trainerTitle: trainerTitle ?? this.trainerTitle,
      favoriteType: favoriteType ?? this.favoriteType,
      bio: bio ?? this.bio,
      createdAtIso: createdAtIso,
      isLocalAccount: isLocalAccount,
    );
  }

  factory UserModel.fromDummyJson(Map<String, dynamic> json, {String? token}) {
    return UserModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      avatarUrl: json['image']?.toString(),
      accessToken: token ?? json['accessToken']?.toString(),
      createdAtIso:
          json['createdAtIso']?.toString() ?? DateTime.now().toIso8601String(),
      isLocalAccount: json['isLocalAccount'] == true,
      trainerTitle:
          json['trainerTitle']?.toString() ?? 'Competitive Doubles Trainer',
      favoriteType: json['favoriteType']?.toString() ?? 'dragon',
      bio: json['bio']?.toString() ??
          'Xây dựng đội hình tối ưu cùng PokéForge.',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'firstName': firstName,
        'lastName': lastName,
        'image': avatarUrl,
        'accessToken': accessToken,
        'trainerTitle': trainerTitle,
        'favoriteType': favoriteType,
        'bio': bio,
        'createdAtIso': createdAtIso,
        'isLocalAccount': isLocalAccount,
      };
}
