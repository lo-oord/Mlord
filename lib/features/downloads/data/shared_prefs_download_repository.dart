import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/download_repository.dart';
import '../domain/download_task.dart';

class SharedPrefsDownloadRepository implements DownloadRepository {
  SharedPrefsDownloadRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'downloads.tasks';

  @override
  List<DownloadTask> read() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const <DownloadTask>[];
    try {
      final List<dynamic> data = jsonDecode(raw) as List<dynamic>;
      return <DownloadTask>[
        for (final Object? value in data)
          if (value is Map<String, dynamic>)
            DownloadTask.fromJson(value.cast<String, Object?>()),
      ];
    } on FormatException {
      return const <DownloadTask>[];
    }
  }

  @override
  Future<void> write(List<DownloadTask> tasks) async {
    final String raw = jsonEncode(<Object?>[
      for (final DownloadTask task in tasks) task.toJson(),
    ]);
    await _prefs.setString(_key, raw);
  }
}
