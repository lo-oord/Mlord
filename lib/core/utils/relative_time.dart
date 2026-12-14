import '../constants/app_strings.dart';

/// Short Arabic relative time used on chapter cards.
String formatRelativeTime(DateTime time, {DateTime? now}) {
  final Duration diff = (now ?? DateTime.now()).difference(time);

  if (diff.inMinutes < 1) return AppStrings.timeJustNow;
  if (diff.inHours < 1) return AppStrings.timeMinutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return AppStrings.timeHoursAgo(diff.inHours);
  if (diff.inDays < 7) return AppStrings.timeDaysAgo(diff.inDays);
  if (diff.inDays < 30) return AppStrings.timeWeeksAgo(diff.inDays ~/ 7);
  if (diff.inDays < 365) return AppStrings.timeMonthsAgo(diff.inDays ~/ 30);
  return AppStrings.timeYearsAgo(diff.inDays ~/ 365);
}
