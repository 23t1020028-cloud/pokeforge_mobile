/// Model tài khoản người dùng đồng bộ với Firebase Auth & `pokeforge_server` (`/api/v1/auth/sync`, `/auth/me`).
class UserModel {
  final int id;
  final String firebaseUid;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String? avatarUrl;
  final String role;
  final bool isActive;
  final String? idToken;
  final String? refreshToken;
  final String trainerTitle;
  final String favoriteType;
  final String bio;
  final String createdAtIso;

  const UserModel({
    required this.id,
    this.firebaseUid = '',
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.avatarUrl,
    this.role = 'user',
    this.isActive = true,
    this.idToken,
    this.refreshToken,
    this.trainerTitle = 'Competitive Doubles Trainer',
    this.favoriteType = 'dragon',
    this.bio = 'Xây dựng đội hình tối ưu cùng PokéForge.',
    required this.createdAtIso,
  });

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isEmpty ? (username.isEmpty ? email : username) : combined;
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
    String? role,
    bool? isActive,
    String? idToken,
    String? refreshToken,
    String? trainerTitle,
    String? favoriteType,
    String? bio,
  }) {
    return UserModel(
      id: id,
      firebaseUid: firebaseUid,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      idToken: idToken ?? this.idToken,
      refreshToken: refreshToken ?? this.refreshToken,
      trainerTitle: trainerTitle ?? this.trainerTitle,
      favoriteType: favoriteType ?? this.favoriteType,
      bio: bio ?? this.bio,
      createdAtIso: createdAtIso,
    );
  }

  factory UserModel.fromServerJson(
    Map<String, dynamic> json, {
    String? idToken,
    String? refreshToken,
  }) {
    final email = (json['email'] ?? '').toString();
    final rawDisplayName = (json['display_name'] ?? '').toString().trim();
    final nameParts = rawDisplayName.isNotEmpty
        ? rawDisplayName.split(RegExp(r'\s+'))
        : (json['firstName'] != null
            ? [json['firstName'].toString(), (json['lastName'] ?? '').toString()]
            : [email.split('@').first]);
    final firstName = nameParts.firstWhere((e) => e.isNotEmpty, orElse: () => 'Trainer');
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ').trim() : '';
    final username = (json['username'] ?? '').toString().trim().isNotEmpty
        ? json['username'].toString().trim()
        : (email.contains('@') ? email.split('@').first : firstName);

    return UserModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firebaseUid: (json['firebase_uid'] ?? '').toString(),
      username: username,
      email: email,
      firstName: firstName,
      lastName: lastName,
      avatarUrl: (json['avatar_url'] ?? json['image'])?.toString(),
      role: (json['role'] ?? 'user').toString(),
      isActive: json['is_active'] != false,
      idToken: idToken ?? json['idToken']?.toString(),
      refreshToken: refreshToken ?? json['refreshToken']?.toString(),
      trainerTitle:
          json['trainerTitle']?.toString() ??
              (json['role'] == 'admin' ? 'Administrator' : 'Competitive Doubles Trainer'),
      favoriteType: json['favoriteType']?.toString() ?? 'dragon',
      bio: json['bio']?.toString() ?? 'Xây dựng đội hình tối ưu cùng PokéForge.',
      createdAtIso: (json['created_at'] ?? json['createdAtIso'])?.toString() ??
          DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firebase_uid': firebaseUid,
        'username': username,
        'email': email,
        'display_name': fullName,
        'firstName': firstName,
        'lastName': lastName,
        'avatar_url': avatarUrl,
        'role': role,
        'is_active': isActive,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'trainerTitle': trainerTitle,
        'favoriteType': favoriteType,
        'bio': bio,
        'created_at': createdAtIso,
      };
}
