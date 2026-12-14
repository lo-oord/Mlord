import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reading_time_repository.dart';

/// Total seconds spent reading, kept after the app closes.
class SharedPrefsReadingTimeRepository implements ReadingTimeRepository {
  SharedPrefsReadingTimeRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'stats.readingSeconds';

  @override
  int readSeconds() => _prefs.getInt(_key) ?? 0;

  @override
  Future<void> writeSeconds(int seconds) async {
    await _prefs.setInt(_key, seconds);
  }
}
