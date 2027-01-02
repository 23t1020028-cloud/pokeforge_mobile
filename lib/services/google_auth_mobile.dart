import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import 'google_auth_result.dart';

GoogleSignIn _createGoogleSignIn() {
  final webClientId = AppConstants.googleWebClientId.trim();
  return GoogleSignIn(
    scopes: const ['email', 'profile'],
    serverClientId: webClientId.isNotEmpty ? webClientId : null,
  );
}

Future<GoogleAuthResult> signInWithGoogleImpl() async {
  final googleSignIn = _createGoogleSignIn();

  GoogleSignInAccount? account;
  try {
    account = await googleSignIn.signIn();
  } on PlatformException catch (e) {
    final msg = '${e.code} ${e.message ?? ''}';
    if (e.code == 'sign_in_canceled') {
      throw Exception('Bạn đã hủy đăng nhập Google.');
    }
    if (e.code == 'network_error') {
      throw Exception('Lỗi kết nối mạng khi đăng nhập Google. Vui lòng thử lại.');
    }
    if (msg.contains('10:') ||
        msg.contains('ApiException: 10') ||
        msg.contains('DEVELOPER_ERROR')) {
      throw Exception(
        'Chưa cấu hình Android OAuth/SHA-1 trên Firebase Console (mã lỗi 10). '
        'Hãy thêm SHA-1 và file google-services.json vào android/app/.',
      );
    }
    if (msg.contains('12500')) {
      throw Exception(
        'Đăng nhập Google thất bại (mã 12500). Kiểm tra Google Play Services và OAuth Consent Screen.',
      );
    }
    throw Exception('Đăng nhập Google thất bại: ${e.message ?? e.code}');
  }

  if (account == null) {
    throw Exception('Bạn đã hủy đăng nhập Google.');
  }

  final auth = await account.authentication;
  final googleIdToken = auth.idToken;
  final googleAccessToken = auth.accessToken;

  final String postBody;
  if (googleIdToken != null && googleIdToken.isNotEmpty) {
    postBody =
        'id_token=${Uri.encodeQueryComponent(googleIdToken)}&providerId=google.com';
  } else if (googleAccessToken != null && googleAccessToken.isNotEmpty) {
    postBody =
        'access_token=${Uri.encodeQueryComponent(googleAccessToken)}&providerId=google.com';
  } else {
    throw Exception(
      'Không lấy được token từ Google. Vui lòng kiểm tra cấu hình google-services.json hoặc GOOGLE_WEB_CLIENT_ID.',
    );
  }

  final uri = Uri.parse(
    'https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp?key=${AppConstants.firebaseApiKey}',
  );

  final res = await http
      .post(
        uri,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'postBody': postBody,
          'requestUri': 'https://${AppConstants.firebaseAuthDomain}',
          'returnIdpCredential': true,
          'returnSecureToken': true,
        }),
      )
      .timeout(const Duration(seconds: 20));

  final data = jsonDecode(res.body) as Map<String, dynamic>;
  if (res.statusCode != 200) {
    final errMsg = data['error']?['message']?.toString() ?? 'UNKNOWN';
    throw Exception('Xác thực Firebase với Google thất bại ($errMsg).');
  }

  final firebaseIdToken = (data['idToken'] ?? '').toString();
  if (firebaseIdToken.isEmpty) {
    throw Exception('Firebase không trả về ID Token.');
  }

  return GoogleAuthResult(
    idToken: firebaseIdToken,
    refreshToken: data['refreshToken']?.toString(),
    email: (data['email'] ?? account.email).toString(),
    displayName: (data['displayName'] ?? account.displayName)?.toString(),
    photoUrl: (data['photoUrl'] ?? account.photoUrl)?.toString(),
    uid: data['localId']?.toString(),
  );
}

Future<void> signOutGoogleImpl() async {
  try {
    final googleSignIn = _createGoogleSignIn();
    if (await googleSignIn.isSignedIn()) {
      await googleSignIn.signOut();
    }
  } catch (_) {}
}
