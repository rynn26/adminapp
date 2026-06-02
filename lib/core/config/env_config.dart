/// Environment configuration using --dart-define for secure credential management.
///
/// Usage at build/run time:
/// ```
/// flutter run --dart-define=SUPABASE_URL=your_url --dart-define=SUPABASE_ANON_KEY=your_key
/// ```
///
/// Falls back to development defaults if not provided.
class EnvConfig {
  EnvConfig._();

  /// Supabase project URL — injected via --dart-define or falls back to dev default.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nnrvcvhvwbxtitpbikpw.supabase.co',
  );

  /// Supabase anonymous key — injected via --dart-define or falls back to dev default.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5ucnZjdmh2d2J4dGl0cGJpa3B3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQ5MzcxNDAsImV4cCI6MjA5MDUxMzE0MH0.ely8bpTiX6xH3a0is53iPa4m0nOO0Jm2PfetHWl1y_g',
  );

  /// Prometheus Pushgateway URL for client-side metrics.
  static const String prometheusPushgatewayUrl = String.fromEnvironment(
    'PROMETHEUS_URL',
    defaultValue: 'http://localhost:9091',
  );

  /// Whether to enable Prometheus metrics pushing (disabled by default to prevent connection errors).
  static const bool enableMetrics = bool.fromEnvironment(
    'ENABLE_METRICS',
    defaultValue: false,
  );

  /// Whether the app is running in production mode (credentials were explicitly provided).
  static bool get isProduction =>
      supabaseUrl != 'https://nnrvcvhvwbxtitpbikpw.supabase.co';
}
