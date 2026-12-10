class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
  static const redirectUrl = 'com.example.payroll://login-callback/';

  static bool get isConfigured =>
      url.isNotEmpty && publishableKey.isNotEmpty;
}
