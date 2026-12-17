import '../../../core/l10n/l10n.dart';
import 'username_rules.dart';

/// Translated reason why a username is not valid.
String usernameIssueMessage(AppLocalizations l10n, UsernameIssue issue) {
  return switch (issue) {
    UsernameIssue.empty => l10n.usernameInvalidEmpty,
    UsernameIssue.tooShort => l10n.usernameInvalidTooShort,
    UsernameIssue.tooLong => l10n.usernameInvalidTooLong,
    UsernameIssue.invalidChars => l10n.usernameInvalidChars,
    UsernameIssue.dots => l10n.usernameInvalidDots,
    UsernameIssue.reserved => l10n.usernameInvalidReserved,
  };
}
