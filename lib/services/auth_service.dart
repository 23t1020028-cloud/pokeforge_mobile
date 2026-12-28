import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/user_model.dart';
import 'storage_service.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Dịch vụ xác thực kết hợp **DummyJSON REST API** (`https://dummyjson.com`):
/// - `POST /auth/login` để lấy `accessToken` và thông tin user thật từ DummyJSON.
/// - `GET /auth/me` với Bearer token để khôi phục hồ sơ khi mở lại app.
/// - `POST /users/add` để đăng ký (vì DummyJSON không lưu DB thật cho user mới,
///   app đồng thời lưu tài khoản đăng ký mới vào SharedPreferences để đăng nhập lại được).
class AuthService {
  final StorageService _storage;
  final http.Client _client;

  AuthService(this._storage, {http.Client? client})
      : _client = client ?? http.Client();

  String _userKey(UserModel user) => user.username.toLowerCase();

  Future<UserModel> _mergeOverride(UserModel user) async {
    final override = await _storage.loadProfileOverride(_userKey(user));
    if (override == null) return user;
    return user.copyWith(
      firstName: override['firstName']?.toString(),
      lastName: override['lastName']?.toString(),
      email: override['email']?.toString(),
      avatarUrl: override['avatarUrl']?.toString(),
      trainerTitle: override['trainerTitle']?.toString(),
      favoriteType: override['favoriteType']?.toString(),
      bio: override['bio']?.toString(),
    );
  }

  Future<UserModel> login({
    required String username,
    required String password,
  }) async {
    final cleanUser = username.trim();
    if (cleanUser.isEmpty || password.isEmpty) {
      throw const AuthException('Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.');
    }

    // 1. Kiểm tra tài khoản đăng ký cục bộ trước (cho phép đăng nhập bằng username hoặc email)
    final localUsers = await _storage.loadLocalUsers();
    final matchedLocal = localUsers.where((u) {
      final un = (u['username'] ?? '').toString().toLowerCase();
      final em = (u['email'] ?? '').toString().toLowerCase();
      final input = cleanUser.toLowerCase();
      return (un == input || em == input) && u['password'] == password;
    }).toList();

    if (matchedLocal.isNotEmpty) {
      final u = matchedLocal.first;
      final model = await _mergeOverride(
        UserModel.fromDummyJson({
          ...u,
          'isLocalAccount': true,
        }, token: 'local_token_${u['username']}'),
      );
      await _storage.saveSessionUser(model.toJson());
      return model;
    }

    // 2. Gọi DummyJSON POST /auth/login
    try {
      final uri = Uri.parse('${AppConstants.dummyJsonBaseUrl}/auth/login');
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': cleanUser,
              'password': password,
              'expiresInMins': 120,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(jsonDecode(response.body));
        final token = data['accessToken']?.toString();
        final model = await _mergeOverride(
          UserModel.fromDummyJson(data, token: token),
        );
        await _storage.saveSessionUser(model.toJson());
        return model;
      }

      if (response.statusCode == 400 || response.statusCode == 401) {
        throw const AuthException(
          'Sai tài khoản hoặc mật khẩu. Thử demo DummyJSON: emilys / emilyspass',
        );
      }
      throw AuthException('Đăng nhập thất bại (HTTP ${response.statusCode}).');
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Không kết nối được DummyJSON. Hãy kiểm tra Internet hoặc đăng ký tài khoản cục bộ.',
      );
    }
  }

  Future<UserModel> register({
    required String username,
    required String email,
    required String password,
    required String fullName,
  }) async {
    final cleanUser = username.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanUser.length < 3) {
      throw const AuthException('Tên đăng nhập phải có ít nhất 3 ký tự.');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw const AuthException('Email không hợp lệ.');
    }
    if (password.length < 6) {
      throw const AuthException('Mật khẩu phải có ít nhất 6 ký tự.');
    }

    final localUsers = await _storage.loadLocalUsers();
    final exists = localUsers.any(
      (u) =>
          (u['username'] ?? '').toString().toLowerCase() ==
              cleanUser.toLowerCase() ||
          (u['email'] ?? '').toString().toLowerCase() == cleanEmail,
    );
    if (exists) {
      throw const AuthException('Username hoặc Email đã tồn tại trên thiết bị.');
    }

    final nameParts = fullName.trim().split(RegExp(r'\s+'));
    final firstName = nameParts.isNotEmpty && nameParts.first.isNotEmpty
        ? nameParts.first
        : cleanUser;
    final lastName =
        nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    // Gửi lên DummyJSON /users/add (simulation endpoint) để giữ đúng luồng REST API
    var assignedId = DateTime.now().millisecondsSinceEpoch % 100000;
    try {
      final uri = Uri.parse('${AppConstants.dummyJsonBaseUrl}/users/add');
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': cleanUser,
              'email': cleanEmail,
              'password': password,
              'firstName': firstName,
              'lastName': lastName,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        assignedId = (json['id'] as num?)?.toInt() ?? assignedId;
      }
    } catch (_) {
      // Cho phép đăng ký cục bộ ngay cả khi offline
    }

    final nowIso = DateTime.now().toIso8601String();
    final record = {
      'id': assignedId,
      'username': cleanUser,
      'email': cleanEmail,
      'password': password,
      'firstName': firstName,
      'lastName': lastName,
      'image': AppConstants.pokemonArtworkUrl(25),
      'trainerTitle': 'Rookie Trainer',
      'favoriteType': 'electric',
      'bio': 'Thành viên mới của PokéForge!',
      'createdAtIso': nowIso,
      'isLocalAccount': true,
    };
    localUsers.add(record);
    await _storage.saveLocalUsers(localUsers);

    final user = UserModel.fromDummyJson(
      record,
      token: 'local_token_$cleanUser',
    );
    await _storage.saveSessionUser(user.toJson());
    return user;
  }

  /// Khôi phục phiên đăng nhập; nếu là tài khoản DummyJSON có accessToken thì xác thực lại với `/auth/me`.
  Future<UserModel?> restoreSession() async {
    final saved = await _storage.loadSessionUser();
    if (saved == null) return null;
    final cachedUser = UserModel.fromDummyJson(saved);

    if (!cachedUser.isLocalAccount &&
        cachedUser.accessToken != null &&
        cachedUser.accessToken!.isNotEmpty) {
      try {
        final uri = Uri.parse('${AppConstants.dummyJsonBaseUrl}/auth/me');
        final res = await _client
            .get(
              uri,
              headers: {'Authorization': 'Bearer ${cachedUser.accessToken}'},
            )
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final json = Map<String, dynamic>.from(jsonDecode(res.body));
          final refreshed = await _mergeOverride(
            UserModel.fromDummyJson(json, token: cachedUser.accessToken),
          );
          await _storage.saveSessionUser(refreshed.toJson());
          return refreshed;
        }
      } catch (_) {
        // Offline hoặc token hết hạn → giữ session cached để vẫn demo mượt
      }
    }
    return _mergeOverride(cachedUser);
  }

  Future<UserModel> updateProfile(UserModel updated) async {
    await _storage.saveProfileOverride(_userKey(updated), {
      'firstName': updated.firstName,
      'lastName': updated.lastName,
      'email': updated.email,
      'avatarUrl': updated.avatarUrl,
      'trainerTitle': updated.trainerTitle,
      'favoriteType': updated.favoriteType,
      'bio': updated.bio,
    });
    await _storage.saveSessionUser(updated.toJson());
    return updated;
  }

  Future<void> logout() => _storage.saveSessionUser(null);
}
