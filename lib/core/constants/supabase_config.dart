/// The Supabase address and key. They come from the private .env file when the
/// app is built with: --dart-define-from-file=.env
class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// False if a value is missing, or if a secret key was pasted by mistake.
  /// A secret key skips all security rules, so the app must never use one.
  static bool get isReady =>
      url.startsWith('https://') &&
      publishableKey.isNotEmpty &&
      !publishableKey.startsWith('sb_secret_');
}
