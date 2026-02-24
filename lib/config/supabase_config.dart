import '../core/config/env_config.dart';

/// Konfigurasi Supabase — delegates to EnvConfig for secure credential management.
/// Credentials are provided via --dart-define at build/run time.
/// Hardcoded values serve as development-only fallback.
class SupabaseConfig {
  static String get supabaseUrl => EnvConfig.supabaseUrl;
  static String get supabaseAnonKey => EnvConfig.supabaseAnonKey;
}
