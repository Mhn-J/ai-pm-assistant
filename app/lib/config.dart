/// 应用编译期配置：云端连接参数由构建时注入（--dart-define），不写入代码库。
class AppConfig {
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');

  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// 网页版地址（网页端「更新」跳转目标）
  static const String webUrl = 'https://mhn-j.github.io/ai-pm-assistant/';
}
