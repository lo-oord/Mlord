/// Options that are not inside google-services.json.
abstract final class FirebaseConfig {
  /// Web OAuth client ID of the Firebase project (client_type 3).
  /// Optional: when empty, Google sign-in uses the Firebase browser flow.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get googleNativeEnabled => googleWebClientId.isNotEmpty;

  static const String androidPackageName = 'com.mlord.app';

  /// Public web page used as the continue URL for email actions.
  static const String continueUrl = 'https://mlord-b5aa4.web.app';
}
