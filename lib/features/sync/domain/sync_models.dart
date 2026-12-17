enum SyncTable {
  libraryEntries('library_entries', 'upsert_library_entries'),
  readingProgress('reading_progress', 'upsert_reading_progress'),
  bookmarks('bookmarks', 'upsert_bookmarks'),
  readingHistory('reading_history', 'upsert_reading_history'),
  readingStatsDaily('reading_stats_daily', 'upsert_reading_stats_daily'),
  userSettings('user_settings', 'upsert_user_settings');

  const SyncTable(this.tableName, this.upsertRpc);

  final String tableName;
  final String upsertRpc;

  static SyncTable? fromName(String value) {
    for (final SyncTable table in SyncTable.values) {
      if (table.tableName == value) return table;
    }
    return null;
  }
}

/// One queued local change waiting for upload.
class SyncOutboxItem {
  const SyncOutboxItem({
    required this.table,
    required this.key,
    required this.operation,
    required this.payload,
    required this.clientUpdatedAt,
    this.attempts = 0,
    required this.createdAt,
  });

  factory SyncOutboxItem.fromJson(Map<String, dynamic> json) {
    return SyncOutboxItem(
      table: SyncTable.fromName(json['table'] as String? ?? '') ??
          SyncTable.libraryEntries,
      key: json['key'] as String? ?? '',
      operation: json['operation'] as String? ?? 'upsert',
      payload: (json['payload'] as Map?)
              ?.cast<String, dynamic>() ??
          <String, dynamic>{},
      clientUpdatedAt:
          DateTime.tryParse(json['client_updated_at'] as String? ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  final SyncTable table;
  final String key;
  final String operation;
  final Map<String, dynamic> payload;
  final DateTime clientUpdatedAt;
  final int attempts;
  final DateTime createdAt;

  String get id => '${table.tableName}::$key';

  SyncOutboxItem copyWith({int? attempts}) {
    return SyncOutboxItem(
      table: table,
      key: key,
      operation: operation,
      payload: payload,
      clientUpdatedAt: clientUpdatedAt,
      attempts: attempts ?? this.attempts,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'table': table.tableName,
        'key': key,
        'operation': operation,
        'payload': payload,
        'client_updated_at': clientUpdatedAt.toUtc().toIso8601String(),
        'attempts': attempts,
        'created_at': createdAt.toUtc().toIso8601String(),
      };
}

/// Local sync bookkeeping kept in SharedPreferences.
class SyncMeta {
  SyncMeta({
    Map<String, String>? cursors,
    Map<String, String>? stamps,
    this.lastSyncedAt,
    this.lastUserId,
  })  : cursors = cursors ?? <String, String>{},
        stamps = stamps ?? <String, String>{};

  factory SyncMeta.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> rawCursors =
        (json['cursors'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
    final Map<String, dynamic> rawStamps =
        (json['stamps'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
    return SyncMeta(
      cursors: <String, String>{
        for (final MapEntry<String, dynamic> entry in rawCursors.entries)
          if (entry.value is String) entry.key: entry.value as String,
      },
      stamps: <String, String>{
        for (final MapEntry<String, dynamic> entry in rawStamps.entries)
          if (entry.value is String) entry.key: entry.value as String,
      },
      lastSyncedAt:
          DateTime.tryParse(json['last_synced_at'] as String? ?? ''),
      lastUserId: json['last_user_id'] as String?,
    );
  }

  final Map<String, String> cursors;
  final Map<String, String> stamps;
  DateTime? lastSyncedAt;
  String? lastUserId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'cursors': cursors,
        'stamps': stamps,
        'last_synced_at': lastSyncedAt?.toUtc().toIso8601String(),
        'last_user_id': lastUserId,
      };
}

enum SyncConflictKind { firstLogin, differentAccount }

enum SyncChoice { merge, accountOnly, deviceOnly }

class SyncConflict {
  const SyncConflict({required this.kind});

  final SyncConflictKind kind;

  bool get isDifferentAccount => kind == SyncConflictKind.differentAccount;
}

class SyncUiState {
  const SyncUiState({
    this.enabled = true,
    this.syncing = false,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.offline = false,
    this.needsReauth = false,
    this.firstSyncDone = false,
    this.conflict,
    this.firstSyncToastTick = 0,
    this.reauthToastTick = 0,
    this.busy = false,
  });

  final bool enabled;
  final bool syncing;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final bool offline;
  final bool needsReauth;
  final bool firstSyncDone;
  final SyncConflict? conflict;
  final int firstSyncToastTick;
  final int reauthToastTick;
  final bool busy;

  bool get hasError => needsReauth;

  SyncUiState copyWith({
    bool? enabled,
    bool? syncing,
    int? pendingCount,
    DateTime? lastSyncedAt,
    bool? offline,
    bool? needsReauth,
    bool? firstSyncDone,
    SyncConflict? conflict,
    bool clearConflict = false,
    int? firstSyncToastTick,
    int? reauthToastTick,
    bool? busy,
  }) {
    return SyncUiState(
      enabled: enabled ?? this.enabled,
      syncing: syncing ?? this.syncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      offline: offline ?? this.offline,
      needsReauth: needsReauth ?? this.needsReauth,
      firstSyncDone: firstSyncDone ?? this.firstSyncDone,
      conflict: clearConflict ? null : conflict ?? this.conflict,
      firstSyncToastTick: firstSyncToastTick ?? this.firstSyncToastTick,
      reauthToastTick: reauthToastTick ?? this.reauthToastTick,
      busy: busy ?? this.busy,
    );
  }
}

/// Result of a pull page from the server.
class SyncPullPage {
  const SyncPullPage({required this.rows, required this.cursor});

  final List<Map<String, dynamic>> rows;
  final String cursor;
}
