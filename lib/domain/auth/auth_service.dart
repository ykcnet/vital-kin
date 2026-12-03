/// 帳號登入（F-15）。實作在 `data/auth`；測試可用假實作。
class AuthSession {
  const AuthSession({required this.userId, required this.email});

  final String userId;
  final String email;
}

abstract interface class AuthService {
  Future<AuthSession?> currentSession();

  Future<void> sendCode(String email);

  Future<AuthSession> verifyCode({
    required String email,
    required String code,
  });

  Future<void> signOut();
}
