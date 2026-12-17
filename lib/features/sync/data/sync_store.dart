import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/sync_models.dart';

/// SharedPreferences-backed local sync bookkeeping: outbox, cursors, last
/// user id and the per-user sync switch. Guest mode never writes here.
class SyncStore {
  SyncStore(this._prefs);

  final SharedPreferences _prefs;

  static const String _stateKey = 'sync.state.v1';
  static const String _outboxKey = 'sync.outbox.v1';

  bool _enabledFor(String uid) => _prefs.getBool('sync.enabled.$uid') ?? true;

  Future<void> setEnabledFor(String uid, bool enabled) async {
    await _prefs.setBool('sync.enabled.$uid', enabled);
  }

  bool enabledFor(String uid) => _enabledFor(uid);

  List<SyncOutboxItem> readOutbox() {
    final String? raw = _prefs.getString(_outboxKey);
    if (raw == null || raw.isEmpty) return <SyncOutboxItem>[];
    try {
      final List<dynamic> data = jsonDecode(raw) as List<dynamic>;
      return <SyncOutboxItem>[
        for (final Object? item in data)
          if (item is Map)
            SyncOutboxItem.fromJson(item.cast<String, dynamic>()),
      ];
    } on FormatException {
      return <SyncOutboxItem>[];
    }
  }

  Future<void> writeOutbox(List<SyncOutboxItem> items) async {
    await _prefs.setString(
      _outboxKey,
      jsonEncode(
        <Map<String, dynamic>>[for (final SyncOutboxItem item in items) item.toJson()],
      ),
    );
  }

  SyncMeta readMeta() {
    final String? raw = _prefs.getString(_stateKey);
    if (raw == null || raw.isEmpty) return SyncMeta();
    try {
      return SyncMeta.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return SyncMeta();
    }
  }

  Future<void> writeMeta(SyncMeta meta) async {
    await _prefs.setString(_stateKey, jsonEncode(meta.toJson()));
  }

  /// True when the outbox has a pending row for this table and key.
  bool hasPending(SyncTable table, String key) {
    for (final SyncOutboxItem item in readOutbox()) {
      if (item.table == table && item.key == key) return true;
    }
    return false;
  }
}
