/// Options that are not inside google-services.json.
abstract final class FirebaseConfig {
  /// Web OAuth client ID of the Firebase project (client_type 3).
  /// This ID is public and also listed in google-services.json.
  static const String _webClientId =
      '671345839419-mij36qt6i858td0nv6tj32klt099j9j3.apps.googleusercontent.com';

  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: _webClientId,
  );

  static bool get googleNativeEnabled => googleWebClientId.isNotEmpty;

  static const String androidPackageName = 'com.mlord.app';

  /// Public web page used as the continue URL for email actions.
  static const String continueUrl = 'https://mlord-b5aa4.web.app';
}
