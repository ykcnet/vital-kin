import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/auth/auth_service.dart';

/// Supabase Email OTP 登入。
class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client);

  final SupabaseClient _client;

  @override
  Future<AuthSession?> currentSession() async {
    final session = _client.auth.currentSession;
    if (session == null) return null;
    return AuthSession(
      userId: session.user.id,
      email: session.user.email ?? '',
    );
  }

  @override
  Future<void> sendCode(String email) async {
    await _client.auth.signInWithOtp(email: email);
  }

  @override
  Future<AuthSession> verifyCode({
    required String email,
    required String code,
  }) async {
    final response = await _client.auth.verifyOTP(
      type: OtpType.email,
      email: email,
      token: code,
    );
    final user = response.user;
    if (user == null) throw StateError('驗證失敗，請重新取得驗證碼');
    return AuthSession(userId: user.id, email: user.email ?? email);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
