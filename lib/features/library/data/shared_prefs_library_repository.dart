import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/library_entry.dart';
import '../domain/library_repository.dart';

/// Keeps the library and reading progress after the app closes.
class SharedPrefsLibraryRepository implements LibraryRepository {
  SharedPrefsLibraryRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _entriesKey = 'library.entries';
  static const String _progressKey = 'library.progress';

  @override
  Map<String, LibraryEntry> read() {
    final String? raw = _prefs.getString(_entriesKey);
    if (raw == null || raw.isEmpty) return <String, LibraryEntry>{};
    try {
      final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;
      return <String, LibraryEntry>{
        for (final MapEntry<String, dynamic> entry in data.entries)
          entry.key: LibraryEntry.fromJson(
            (entry.value as Map<String, dynamic>).cast<String, Object?>(),
          ),
      };
    } on FormatException {
      return <String, LibraryEntry>{};
    }
  }

  @override
  Future<void> write(Map<String, LibraryEntry> entries) async {
    final Map<String, Object?> data = <String, Object?>{
      for (final MapEntry<String, LibraryEntry> entry in entries.entries)
        entry.key: entry.value.toJson(),
    };
    await _prefs.setString(_entriesKey, jsonEncode(data));
  }

  @override
  Map<String, Set<double>> readProgress() {
    final String? raw = _prefs.getString(_progressKey);
    if (raw == null || raw.isEmpty) return <String, Set<double>>{};
    try {
      final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;
      return <String, Set<double>>{
        for (final MapEntry<String, dynamic> entry in data.entries)
          entry.key: <double>{
            for (final Object? value in entry.value as List<dynamic>)
              if (value is num) value.toDouble(),
          },
      };
    } on FormatException {
      return <String, Set<double>>{};
    }
  }

  @override
  Future<void> writeProgress(Map<String, Set<double>> progress) async {
    final Map<String, Object?> data = <String, Object?>{
      for (final MapEntry<String, Set<double>> entry in progress.entries)
        entry.key: entry.value.toList()..sort(),
    };
    await _prefs.setString(_progressKey, jsonEncode(data));
  }
}
