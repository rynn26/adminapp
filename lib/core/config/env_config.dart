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
    defaultValue: 'https://ahnlwmrkdgtupeasczhp.supabase.co',
  );

  /// Supabase anonymous key — injected via --dart-define or falls back to dev default.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFobmx3bXJrZGd0dXBlYXNjemhwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzEyNjU5MTQsImV4cCI6MjA4Njg0MTkxNH0.nSdraaMQ-eKtS5NEkNcZv7Tg4u2raKSqdt7v9fv1l2Y',
  );

  /// Prometheus Pushgateway URL for client-side metrics.
  static const String prometheusPushgatewayUrl = String.fromEnvironment(
    'PROMETHEUS_URL',
    defaultValue: 'http://localhost:9091',
  );

  /// Whether the app is running in production mode (credentials were explicitly provided).
  static bool get isProduction =>
      supabaseUrl != 'https://ahnlwmrkdgtupeasczhp.supabase.co';
}
