import '../../../core/l10n/l10n.dart';
import '../domain/auth_repository.dart';

/// Turns an error thrown by the auth layer into one translated message.
String authErrorMessage(AppLocalizations l10n, Object error) {
  if (error is AuthFailure) {
    switch (error.code) {
      case 'invalid_credentials':
        return l10n.authErrorInvalidCredentials;
      case 'email_not_confirmed':
        return l10n.authErrorEmailNotConfirmed;
      case 'rate_limited':
        return l10n.authErrorRateLimited;
      case 'network':
        return l10n.authErrorNetwork;
      case 'email_taken':
        return l10n.authErrorEmailTaken;
      case 'weak_password':
        return l10n.authErrorWeakPassword;
      case 'same_password':
        return l10n.authErrorSamePassword;
      case 'wrong_password':
        return l10n.authErrorWrongPassword;
      case 'google_unavailable':
        return l10n.authErrorGoogleUnavailable;
      case 'google_config':
        return l10n.authErrorGoogleConfig;
      case 'google_in_use':
        return l10n.authErrorGoogleInUse;
      case 'reauth_required':
        return l10n.authErrorReauthRequired;
      case 'cancelled':
        return l10n.authErrorCancelled;
      case 'unavailable':
        return l10n.authErrorUnavailable;
      case 'too_many_attempts':
        return l10n.authErrorTooManyAttempts;
      case 'email_invalid':
        return l10n.authErrorEmailInvalid;
      case 'last_identity':
        return l10n.authErrorLastIdentity;
      case 'delete_failed':
        return l10n.authErrorDeleteFailed;
      case 'not_authenticated':
        return l10n.authErrorSignInRequired;
      case 'underage':
        return l10n.authBirthDateUnderage;
      case 'birth_date_invalid':
        return l10n.authBirthDateInvalid;
      case 'username_taken':
        return l10n.usernameTaken;
      case 'username_invalid':
        return l10n.usernameInvalidChars;
      case 'username_cooldown':
        return l10n.profileUsernameChanged;
      case 'terms_required':
        return l10n.authTermsRequired;
      case 'display_name_required':
        return l10n.authDisplayNameRequired;
      case 'display_name_too_long':
        return l10n.authDisplayNameTooLong;
      case 'photo_too_large':
        return l10n.profilePhotoFailed;
      case 'signup_disabled':
        return l10n.authErrorUnavailable;
      case 'user_banned':
        return l10n.authErrorUnavailable;
      default:
        return l10n.authErrorUnknown;
    }
  }
  return l10n.authErrorUnknown;
}
