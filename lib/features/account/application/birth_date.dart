/// Pure date helpers for the birth date field and the minimum account age.
const int minimumAccountAge = 13;
const int oldestAccountAge = 100;

bool isLeapYear(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

int daysInMonth(int year, int month) {
  switch (month) {
    case 2:
      return isLeapYear(year) ? 29 : 28;
    case 4:
    case 6:
    case 9:
    case 11:
      return 30;
    default:
      return 31;
  }
}

/// Clamps a day to the real length of the month (for example 31 -> 28).
int clampDay(int year, int month, int day) {
  final int max = daysInMonth(year, month);
  if (day < 1) return 1;
  if (day > max) return max;
  return day;
}

/// Returns a date-only value, or null when it is in the future, too old or
/// otherwise impossible.
DateTime? normalizeBirthDate(DateTime? value, {DateTime? now}) {
  if (value == null) return null;
  final DateTime today = (now ?? DateTime.now()).toLocal();
  final DateTime todayDate = DateTime(today.year, today.month, today.day);
  final DateTime day = DateTime(value.year, value.month, value.day);
  if (day.isAfter(todayDate)) return null;
  if (day.year < todayDate.year - oldestAccountAge) return null;
  if (value.month < 1 || value.month > 12) return null;
  if (value.day < 1 || value.day > daysInMonth(value.year, value.month)) {
    return null;
  }
  return day;
}

int ageOn(DateTime birthDate, {DateTime? now}) {
  final DateTime today = (now ?? DateTime.now()).toLocal();
  int age = today.year - birthDate.year;
  if (today.month < birthDate.month ||
      (today.month == birthDate.month && today.day < birthDate.day)) {
    age--;
  }
  return age;
}

bool isAtLeastAge(DateTime birthDate, int years, {DateTime? now}) =>
    ageOn(birthDate, now: now) >= years;

/// True when the date is valid and the user is at least 13 years old.
bool canRegisterWithBirthDate(DateTime? birthDate, {DateTime? now}) {
  final DateTime? normalized = normalizeBirthDate(birthDate, now: now);
  if (normalized == null) return false;
  return isAtLeastAge(normalized, minimumAccountAge, now: now);
}

/// Years offered by the picker, newest first.
List<int> birthDateYears({DateTime? now}) {
  final int current = (now ?? DateTime.now()).toLocal().year;
  return <int>[
    for (int year = current; year >= current - oldestAccountAge; year--) year,
  ];
}

String birthDateIso(DateTime date) {
  final String year = date.year.toString().padLeft(4, '0');
  final String month = date.month.toString().padLeft(2, '0');
  final String day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
