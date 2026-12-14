import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reader_progress.dart';
import '../domain/reader_progress_repository.dart';

/// Keeps the last reading place of every manga after the app closes.
class SharedPrefsReaderProgressRepository implements ReaderProgressRepository {
  SharedPrefsReaderProgressRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'reader.progress';

  @override
  Map<String, ReaderProgress> read() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <String, ReaderProgress>{};
    try {
      final Map<String, dynamic> data =
          jsonDecode(raw) as Map<String, dynamic>;
      return <String, ReaderProgress>{
        for (final MapEntry<String, dynamic> entry in data.entries)
          entry.key: ReaderProgress.fromJson(
            (entry.value as Map<String, dynamic>).cast<String, Object?>(),
          ),
      };
    } on FormatException {
      return <String, ReaderProgress>{};
    }
  }

  @override
  Future<void> write(Map<String, ReaderProgress> progress) async {
    final Map<String, Object?> data = <String, Object?>{
      for (final MapEntry<String, ReaderProgress> entry in progress.entries)
        entry.key: entry.value.toJson(),
    };
    await _prefs.setString(_key, jsonEncode(data));
  }
}
