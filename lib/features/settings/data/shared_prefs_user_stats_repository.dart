import 'package:shared_preferences/shared_preferences.dart';

import '../domain/user_stats_repository.dart';

class SharedPrefsUserStatsRepository implements UserStatsRepository {
  SharedPrefsUserStatsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _streakKey = 'stats.streak';
  static const String _lastOpenKey = 'stats.lastOpen';

  @override
  int readStreak() => _prefs.getInt(_streakKey) ?? 0;

  @override
  Future<int> recordOpen(DateTime now) async {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String? last = _prefs.getString(_lastOpenKey);
    int streak = readStreak();

    if (last == null) {
      streak = 1;
    } else {
      final DateTime lastDay = DateTime.parse(last);
      final int gap = today.difference(lastDay).inDays;
      if (gap == 0) {
        if (streak == 0) streak = 1;
      } else if (gap == 1) {
        streak += 1;
      } else {
        streak = 1;
      }
    }

    await _prefs.setInt(_streakKey, streak);
    await _prefs.setString(_lastOpenKey, today.toIso8601String());
    return streak;
  }
}
