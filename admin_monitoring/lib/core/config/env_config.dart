/// Environment configuration for admin_monitoring.
class EnvConfig {
  EnvConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nnrvcvhvwbxtitpbikpw.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5ucnZjdmh2d2J4dGl0cGJpa3B3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQ5MzcxNDAsImV4cCI6MjA5MDUxMzE0MH0.ely8bpTiX6xH3a0is53iPa4m0nOO0Jm2PfetHWl1y_g',
  );
}
