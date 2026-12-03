/// Supabase 連線設定；金鑰只從 dart-define 或本機 .env 注入，不進版控。
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get key => publishableKey.isNotEmpty ? publishableKey : anonKey;

  static bool get configured => url.isNotEmpty && key.isNotEmpty;
}
