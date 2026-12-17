import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reading_history_item.dart';

class SharedPrefsReadingHistoryRepository {
  SharedPrefsReadingHistoryRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'sync.history.v1';
  static const int maxEntries = 200;

  List<ReadingHistoryItem> read() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <ReadingHistoryItem>[];
    try {
      final List<dynamic> data = jsonDecode(raw) as List<dynamic>;
      return <ReadingHistoryItem>[
        for (final Object? item in data)
          if (item is Map)
            ReadingHistoryItem.fromJson(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return <ReadingHistoryItem>[];
    }
  }

  Future<void> write(List<ReadingHistoryItem> items) async {
    final List<ReadingHistoryItem> sorted = items.toList()
      ..sort(
        (ReadingHistoryItem a, ReadingHistoryItem b) =>
            b.readAt.compareTo(a.readAt),
      );
    final List<ReadingHistoryItem> trimmed = sorted.length > maxEntries
        ? sorted.sublist(0, maxEntries)
        : sorted;
    await _prefs.setString(
      _key,
      jsonEncode(
        <Map<String, Object?>>[
          for (final ReadingHistoryItem item in trimmed) item.toJson(),
        ],
      ),
    );
  }
}
