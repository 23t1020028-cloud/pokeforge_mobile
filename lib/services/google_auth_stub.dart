class GoogleAuthResult {
  final String idToken;
  final String? refreshToken;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final String? uid;

  const GoogleAuthResult({
    required this.idToken,
    this.refreshToken,
    this.email,
    this.displayName,
    this.photoUrl,
    this.uid,
  });
}

Future<GoogleAuthResult> signInWithGoogleImpl() async {
  throw UnsupportedError(
    'Đăng nhập Google nhanh hiện chỉ hỗ trợ trên bản Web.',
  );
}
