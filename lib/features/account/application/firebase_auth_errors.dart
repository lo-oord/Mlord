/// Maps stable Firebase Auth error codes to the app's [AuthFailure] codes.
/// Kept free of Flutter imports so the unit tests can cover every case.
String? authFailureCodeForFirebase(String code) {
  switch (code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
    case 'invalid-login-credentials':
    case 'user-mismatch':
      return 'invalid_credentials';
    case 'email-already-in-use':
      return 'email_taken';
    case 'weak-password':
      return 'weak_password';
    case 'invalid-email':
    case 'missing-email':
      return 'email_invalid';
    case 'too-many-requests':
      return 'rate_limited';
    case 'user-disabled':
    case 'user-banned':
      return 'user_banned';
    case 'requires-recent-login':
      return 'reauth_required';
    case 'network-request-failed':
    case 'web-context-canceled-network':
      return 'network';
    case 'credential-already-in-use':
    case 'provider-already-linked':
    case 'account-exists-with-different-credential':
      return 'google_in_use';
    case 'no-such-provider':
      return 'last_identity';
    case 'cancelled-popup-request':
    case 'web-context-canceled':
    case 'popup-closed-by-user':
      return 'cancelled';
    case 'operation-not-allowed':
    case 'unauthorized-domain':
    case 'invalid-oauth-provider':
    case 'invalid-oauth-client-id':
      return 'google_config';
    case 'signup-disabled':
      return 'signup_disabled';
    case 'same-password':
      return 'same_password';
    default:
      return null;
  }
}
