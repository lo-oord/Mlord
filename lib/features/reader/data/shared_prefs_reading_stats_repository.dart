import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reading_stats.dart';

class SharedPrefsReadingStatsRepository {
  SharedPrefsReadingStatsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'sync.daily_stats.v1';

  Map<String, DailyReadingStats> read() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <String, DailyReadingStats>{};
    try {
      final Map<String, dynamic> data =
          jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, DailyReadingStats> result =
          <String, DailyReadingStats>{};
      for (final MapEntry<String, dynamic> entry in data.entries) {
        final Map<String, dynamic>? row =
            entry.value is Map ? (entry.value as Map).cast<String, dynamic>() : null;
        if (row == null) continue;
        result[entry.key] = DailyReadingStats(
          secondsRead: (row['secondsRead'] as num?)?.toInt() ?? 0,
          chaptersRead: (row['chaptersRead'] as num?)?.toInt() ?? 0,
          clientUpdatedAt:
              DateTime.tryParse(row['clientUpdatedAt'] as String? ?? '') ??
                  DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        );
      }
      return result;
    } on FormatException {
      return <String, DailyReadingStats>{};
    }
  }

  Future<void> write(Map<String, DailyReadingStats> stats) async {
    final Map<String, Object?> data = <String, Object?>{
      for (final MapEntry<String, DailyReadingStats> entry in stats.entries)
        entry.key: <String, Object?>{
          'secondsRead': entry.value.secondsRead,
          'chaptersRead': entry.value.chaptersRead,
          'clientUpdatedAt':
              entry.value.clientUpdatedAt.toUtc().toIso8601String(),
        },
    };
    await _prefs.setString(_key, jsonEncode(data));
  }
}
