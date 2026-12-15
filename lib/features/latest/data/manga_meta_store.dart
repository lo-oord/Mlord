import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/manga_meta.dart';

/// Keeps the extra work facts for twelve hours on disk.
class MangaMetaStore {
  MangaMetaStore(this._prefs);

  static const Duration ttl = Duration(hours: 12);
  static const String _key = 'latest.meta';
  static const int _maxEntries = 400;

  final SharedPreferences _prefs;
  final Map<String, MangaMeta> _memory = <String, MangaMeta>{};
  final Map<String, DateTime> _times = <String, DateTime>{};
  bool _loaded = false;

  void _ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    final String? raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final Map<String, dynamic> json = jsonDecode(raw) as Map<String, dynamic>;
      for (final MapEntry<String, dynamic> entry in json.entries) {
        final Map<String, dynamic> value = entry.value as Map<String, dynamic>;
        final int at = (value['at'] as num?)?.toInt() ?? 0;
        final DateTime time = DateTime.fromMillisecondsSinceEpoch(at);
        if (DateTime.now().difference(time) > ttl) continue;
        _times[entry.key] = time;
        _memory[entry.key] = MangaMeta.fromJson(
          (value['data'] as Map<String, dynamic>).cast<String, Object?>(),
        );
      }
    } on Object {
      // A broken cache is the same as an empty one.
    }
  }

  Future<void> clear() async {
    _memory.clear();
    _times.clear();
    _loaded = true;
    await _prefs.remove(_key);
  }

  MangaMeta? read(String id) {
    _ensureLoaded();
    final DateTime? at = _times[id];
    if (at == null || DateTime.now().difference(at) > ttl) return null;
    return _memory[id];
  }

  void write(String key, MangaMeta meta) {
    _ensureLoaded();
    _memory[key] = meta;
    _times[key] = DateTime.now();
    while (_times.length > _maxEntries) {
      final String oldest = _times.entries
          .reduce(
            (MapEntry<String, DateTime> a, MapEntry<String, DateTime> b) =>
                a.value.isBefore(b.value) ? a : b,
          )
          .key;
      _times.remove(oldest);
      _memory.remove(oldest);
    }
    unawaited(_flush());
  }

  Future<void> _flush() async {
    final Map<String, Object?> json = <String, Object?>{
      for (final MapEntry<String, MangaMeta> entry in _memory.entries)
        entry.key: <String, Object?>{
          'at': _times[entry.key]!.millisecondsSinceEpoch,
          'data': entry.value.toJson(),
        },
    };
    await _prefs.setString(_key, jsonEncode(json));
  }
}

/// Runs the lazy metadata requests three at a time.
class MetaRequestQueue {
  MetaRequestQueue({this.maxConcurrent = 3});

  final int maxConcurrent;
  int _running = 0;
  final List<Completer<void>> _waiting = <Completer<void>>[];

  Future<T> run<T>(Future<T> Function() task) async {
    if (_running >= maxConcurrent) {
      final Completer<void> waiter = Completer<void>();
      _waiting.add(waiter);
      await waiter.future;
    }
    _running++;
    try {
      return await task();
    } finally {
      _running--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }
}
