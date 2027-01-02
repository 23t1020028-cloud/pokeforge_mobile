import 'dart:convert';
import 'dart:js_interop';
import 'google_auth_result.dart';

@JS('pfSignInWithGoogle')
external JSPromise<JSString> _pfSignInWithGoogle();

Future<GoogleAuthResult> signInWithGoogleImpl() async {
  final raw = (await _pfSignInWithGoogle().toDart).toDart;
  final data = jsonDecode(raw) as Map<String, dynamic>;
  if (data['error'] != null) {
    throw Exception(data['error'].toString());
  }
  final idToken = (data['idToken'] ?? '').toString();
  if (idToken.isEmpty) {
    throw Exception('Không lấy được token từ Google.');
  }
  return GoogleAuthResult(
    idToken: idToken,
    refreshToken: data['refreshToken']?.toString(),
    email: data['email']?.toString(),
    displayName: data['displayName']?.toString(),
    photoUrl: data['photoUrl']?.toString(),
    uid: data['uid']?.toString(),
  );
}

Future<void> signOutGoogleImpl() async {}
