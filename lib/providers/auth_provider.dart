import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  UserModel? _user;
  bool _isLoading = false;
  bool _initialized = false;
  String? _error;

  AuthProvider(this._authService) {
    init();
  }

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  bool get initialized => _initialized;
  String? get error => _error;

  /// Khóa dùng để lưu team theo từng user (hoặc 'guest' nếu chưa đăng nhập).
  String get storageUserKey =>
      _user != null ? _user!.email.toLowerCase() : 'guest';

  Future<void> init() async {
    _user = await _authService.restoreSession();
    _initialized = true;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _authService.login(email: email, password: password);
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _authService.register(
        email: email,
        password: password,
        fullName: fullName,
      );
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _authService.loginWithGoogle();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    required String email,
    required String trainerTitle,
    required String favoriteType,
    required String bio,
    String? avatarUrl,
  }) async {
    if (_user == null) return;
    final next = _user!.copyWith(
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
      trainerTitle: trainerTitle.trim(),
      favoriteType: favoriteType,
      bio: bio.trim(),
      avatarUrl: avatarUrl,
    );
    _user = await _authService.updateProfile(next);
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
