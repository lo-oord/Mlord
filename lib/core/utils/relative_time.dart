import '../l10n/l10n.dart';

/// Short localized relative time used on chapter cards.
String formatRelativeTime(
  AppLocalizations l10n,
  DateTime time, {
  DateTime? now,
}) {
  final Duration diff = (now ?? DateTime.now()).difference(time);

  if (diff.inMinutes < 1) return l10n.timeJustNow;
  if (diff.inHours < 1) return l10n.timeMinutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return l10n.timeHoursAgo(diff.inHours);
  if (diff.inDays < 7) return l10n.timeDaysAgo(diff.inDays);
  if (diff.inDays < 30) return l10n.timeWeeksAgo(diff.inDays ~/ 7);
  if (diff.inDays < 365) return l10n.timeMonthsAgo(diff.inDays ~/ 30);
  return l10n.timeYearsAgo(diff.inDays ~/ 365);
}
