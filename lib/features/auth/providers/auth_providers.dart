import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../data/auth/supabase_auth_service.dart';
import '../../../domain/auth/auth_service.dart';

/// 尚未設定 Supabase 時為 null。
final Provider<AuthService?> authServiceProvider = Provider<AuthService?>(
  (ref) {
    if (!SupabaseConfig.configured) return null;
    return SupabaseAuthService(Supabase.instance.client);
  },
);

final FutureProvider<AuthSession?> authSessionProvider =
    FutureProvider<AuthSession?>((ref) async {
  final service = ref.watch(authServiceProvider);
  return service?.currentSession();
});
