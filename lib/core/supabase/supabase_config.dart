/// Build-time Supabase and Google configuration.
///
/// Values come from `--dart-define` in CI and never live in the repository.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Deep link used for email confirmation, recovery and email change.
  static const String redirectUri = 'com.mlord.app://auth-callback';

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  static bool get googleEnabled => googleWebClientId.isNotEmpty;

  /// Public URL of an object inside the public `avatars` bucket.
  static String avatarPublicUrl(String path) {
    final String encoded = path
        .split('/')
        .where((String part) => part.isNotEmpty)
        .map(Uri.encodeComponent)
        .join('/');
    return '$url/storage/v1/object/public/avatars/$encoded';
  }
}
