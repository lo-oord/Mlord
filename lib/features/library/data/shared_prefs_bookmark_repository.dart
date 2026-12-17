import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/bookmark.dart';

class SharedPrefsBookmarkRepository {
  SharedPrefsBookmarkRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'sync.bookmarks.v1';

  List<Bookmark> read() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <Bookmark>[];
    try {
      final List<dynamic> data = jsonDecode(raw) as List<dynamic>;
      return <Bookmark>[
        for (final Object? item in data)
          if (item is Map)
            Bookmark.fromJson(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return <Bookmark>[];
    }
  }

  Future<void> write(List<Bookmark> bookmarks) async {
    await _prefs.setString(
      _key,
      jsonEncode(
        <Map<String, Object?>>[for (final Bookmark item in bookmarks) item.toJson()],
      ),
    );
  }
}
