import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/user_model.dart';
import 'google_auth_helper.dart';
import 'storage_service.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Xác thực thật qua **Firebase Auth REST API** (project `pokeforge-28d92`)
/// và đồng bộ tài khoản với backend **`pokeforge_server`**:
/// - `POST /api/v1/auth/sync` (Bearer Firebase ID Token)
/// - `GET /api/v1/auth/me`
/// - `PATCH /api/v1/auth/me`
/// - `POST /api/v1/auth/logout`
class AuthService {
  final StorageService _storage;
  final http.Client _client;
  final String _firebaseApiKey;
  final String _serverBaseUrl;

  AuthService(
    this._storage, {
    http.Client? client,
    this._firebaseApiKey = AppConstants.firebaseApiKey,
    this._serverBaseUrl = AppConstants.serverApiBaseUrl,
  }) : _client = client ?? http.Client();

  String _userKey(UserModel user) => user.email.toLowerCase();

  Future<UserModel> _mergeOverride(UserModel user) async {
    final override = await _storage.loadProfileOverride(_userKey(user));
    if (override == null) return user;
    return user.copyWith(
      trainerTitle: override['trainerTitle']?.toString(),
      favoriteType: override['favoriteType']?.toString(),
      bio: override['bio']?.toString(),
    );
  }

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_PASSWORD':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Sai email hoặc mật khẩu.';
      case 'USER_DISABLED':
        return 'Tài khoản này đã bị vô hiệu hóa.';
      case 'EMAIL_EXISTS':
        return 'Email này đã được đăng ký.';
      case 'INVALID_EMAIL':
        return 'Địa chỉ email không hợp lệ.';
      case 'WEAK_PASSWORD':
        return 'Mật khẩu quá yếu (cần ít nhất 6 ký tự).';
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'Quá nhiều lần thử. Vui lòng thử lại sau.';
      default:
        return 'Xác thực Firebase thất bại ($code).';
    }
  }

  Future<UserModel> _syncWithServer({
    required String idToken,
    String? refreshToken,
    String? fallbackEmail,
    String? fallbackDisplayName,
    String? fallbackUid,
  }) async {
    final uri = Uri.parse('$_serverBaseUrl/auth/sync');
    final res = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final userJson = Map<String, dynamic>.from(
        (body['data']?['user'] as Map?) ?? {},
      );
      if (userJson.isEmpty) {
        throw const AuthException('Server không trả về thông tin tài khoản.');
      }
      if ((userJson['display_name'] ?? '').toString().trim().isEmpty &&
          fallbackDisplayName != null &&
          fallbackDisplayName.isNotEmpty) {
        userJson['display_name'] = fallbackDisplayName;
      }
      if ((userJson['email'] ?? '').toString().trim().isEmpty &&
          fallbackEmail != null) {
        userJson['email'] = fallbackEmail;
      }
      if ((userJson['firebase_uid'] ?? '').toString().isEmpty &&
          fallbackUid != null) {
        userJson['firebase_uid'] = fallbackUid;
      }
      final model = await _mergeOverride(
        UserModel.fromServerJson(
          userJson,
          idToken: idToken,
          refreshToken: refreshToken,
        ),
      );
      await _storage.saveSessionUser(model.toJson());
      return model;
    }

    String serverMsg = 'Không đồng bộ được tài khoản với server (HTTP ${res.statusCode}).';
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['message'] != null) serverMsg = body['message'].toString();
    } catch (_) {}
    throw AuthException(serverMsg);
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Vui lòng nhập đầy đủ email và mật khẩu.');
    }

    try {
      final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$_firebaseApiKey',
      );
      final res = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': cleanEmail,
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        final code = data['error']?['message']?.toString() ?? 'UNKNOWN';
        throw AuthException(_mapFirebaseError(code));
      }

      final idToken = data['idToken']?.toString() ?? '';
      final refreshToken = data['refreshToken']?.toString();
      final displayName = data['displayName']?.toString();
      final uid = data['localId']?.toString();

      return await _syncWithServer(
        idToken: idToken,
        refreshToken: refreshToken,
        fallbackEmail: cleanEmail,
        fallbackDisplayName: displayName,
        fallbackUid: uid,
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Không kết nối được tới Firebase hoặc pokeforge_server. Kiểm tra Internet.',
      );
    }
  }

  Future<UserModel> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = fullName.trim();
    if (cleanName.isEmpty) {
      throw const AuthException('Vui lòng nhập tên hiển thị.');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw const AuthException('Email không hợp lệ.');
    }
    if (password.length < 6) {
      throw const AuthException('Mật khẩu phải có ít nhất 6 ký tự.');
    }

    try {
      final signUpUri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$_firebaseApiKey',
      );
      final res = await _client
          .post(
            signUpUri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': cleanEmail,
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        final code = data['error']?['message']?.toString() ?? 'UNKNOWN';
        throw AuthException(_mapFirebaseError(code));
      }

      var idToken = data['idToken']?.toString() ?? '';
      final refreshToken = data['refreshToken']?.toString();
      final uid = data['localId']?.toString();

      // Cập nhật displayName lên Firebase trước khi sync về server
      try {
        final updateUri = Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:update?key=$_firebaseApiKey',
        );
        final uRes = await _client
            .post(
              updateUri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'idToken': idToken,
                'displayName': cleanName,
                'returnSecureToken': true,
              }),
            )
            .timeout(const Duration(seconds: 10));
        if (uRes.statusCode == 200) {
          final uData = jsonDecode(uRes.body) as Map<String, dynamic>;
          if (uData['idToken'] != null) {
            idToken = uData['idToken'].toString();
          }
        }
      } catch (_) {}

      return await _syncWithServer(
        idToken: idToken,
        refreshToken: refreshToken,
        fallbackEmail: cleanEmail,
        fallbackDisplayName: cleanName,
        fallbackUid: uid,
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Không thể đăng ký lúc này. Kiểm tra kết nối Internet.',
      );
    }
  }

  /// Đăng nhập / đăng ký nhanh bằng Google (Mobile native Google Sign-In + Web Popup) và sync lên `pokeforge_server`.
  Future<UserModel> loginWithGoogle() async {
    try {
      final result = await signInWithGoogleImpl();
      return await _syncWithServer(
        idToken: result.idToken,
        refreshToken: result.refreshToken,
        fallbackEmail: result.email,
        fallbackDisplayName: result.displayName,
        fallbackUid: result.uid,
      );
    } on AuthException {
      rethrow;
    } on UnsupportedError catch (e) {
      throw AuthException(e.message ?? 'Thiết bị không hỗ trợ đăng nhập Google.');
    } catch (e) {
      throw AuthException(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<String?> _refreshFirebaseToken(String refreshToken) async {
    try {
      final uri = Uri.parse(
        'https://securetoken.googleapis.com/v1/token?key=$_firebaseApiKey',
      );
      final res = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/x-www-form-urlencoded'},
            body: 'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(refreshToken)}',
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return data['id_token']?.toString();
      }
    } catch (_) {}
    return null;
  }

  /// Khôi phục phiên đăng nhập bằng refreshToken của Firebase & xác thực với `/api/v1/auth/me`.
  Future<UserModel?> restoreSession() async {
    final saved = await _storage.loadSessionUser();
    if (saved == null) return null;
    final cached = UserModel.fromServerJson(saved);

    var token = cached.idToken;
    if (cached.refreshToken != null && cached.refreshToken!.isNotEmpty) {
      final refreshed = await _refreshFirebaseToken(cached.refreshToken!);
      if (refreshed != null && refreshed.isNotEmpty) {
        token = refreshed;
      }
    }

    if (token != null && token.isNotEmpty) {
      try {
        final uri = Uri.parse('$_serverBaseUrl/auth/me');
        final res = await _client
            .get(uri, headers: {'Authorization': 'Bearer $token'})
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final userJson = Map<String, dynamic>.from(
            (body['data']?['user'] as Map?) ?? {},
          );
          final model = await _mergeOverride(
            UserModel.fromServerJson(
              userJson,
              idToken: token,
              refreshToken: cached.refreshToken,
            ),
          );
          await _storage.saveSessionUser(model.toJson());
          return model;
        }
        if (res.statusCode == 401 || res.statusCode == 403) {
          await _storage.saveSessionUser(null);
          return null;
        }
      } catch (_) {}
    }
    return _mergeOverride(cached.copyWith(idToken: token));
  }

  Future<UserModel> updateProfile(UserModel updated) async {
    // Lưu phần thông tin mở rộng phía Trainer ở local
    await _storage.saveProfileOverride(_userKey(updated), {
      'trainerTitle': updated.trainerTitle,
      'favoriteType': updated.favoriteType,
      'bio': updated.bio,
    });

    // Đồng bộ display_name & avatar_url lên server (nếu server đã có PATCH /auth/me)
    if (updated.idToken != null && updated.idToken!.isNotEmpty) {
      try {
        final uri = Uri.parse('$_serverBaseUrl/auth/me');
        final res = await _client
            .patch(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer ${updated.idToken}',
              },
              body: jsonEncode({
                'display_name': updated.fullName,
                'avatar_url': updated.avatarUrl,
              }),
            )
            .timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final userJson = Map<String, dynamic>.from(
            (body['data']?['user'] as Map?) ?? {},
          );
          if (userJson.isNotEmpty) {
            final synced = await _mergeOverride(
              UserModel.fromServerJson(
                userJson,
                idToken: updated.idToken,
                refreshToken: updated.refreshToken,
              ),
            );
            await _storage.saveSessionUser(synced.toJson());
            return synced;
          }
        }
      } catch (_) {}
    }

    await _storage.saveSessionUser(updated.toJson());
    return updated;
  }

  Future<void> logout() async {
    try {
      await signOutGoogleImpl();
    } catch (_) {}
    try {
      await _client
          .post(Uri.parse('$_serverBaseUrl/auth/logout'))
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
    await _storage.saveSessionUser(null);
  }
}
