/// Signed-in user data that the UI needs, without any backend types.
class AccountUser {
  const AccountUser({
    required this.uid,
    this.email,
    this.emailVerified = false,
    this.providerIds = const <String>{},
    this.displayName,
  });

  final String uid;
  final String? email;
  final bool emailVerified;

  /// Firebase provider IDs such as `password` and `google.com`.
  final Set<String> providerIds;
  final String? displayName;

  bool get hasGoogleProvider =>
      providerIds.contains('google.com') || providerIds.contains('google');

  bool get hasPasswordProvider =>
      providerIds.contains('password') || providerIds.contains('email');
}
