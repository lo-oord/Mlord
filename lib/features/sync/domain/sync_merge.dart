import 'sync_models.dart';

/// Pure merge rules for sync. Kept free of Flutter and network code so unit
/// tests can cover every conflict case.

DateTime? parseSyncTime(Object? value) {
  if (value is DateTime) return value.toUtc();
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toUtc();
  }
  return null;
}

String? syncTimeText(DateTime? value) => value?.toUtc().toIso8601String();

DateTime latestTime(DateTime? a, DateTime? b) {
  if (a == null) return b ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  if (b == null) return a;
  return a.isAfter(b) ? a : b;
}

bool isDeletedRow(Map<String, dynamic>? row) {
  final Object? value = row?['deleted_at'];
  return value is String && value.isNotEmpty;
}

/// Newest wins on client_updated_at. Equal timestamps prefer the remote copy
/// so a repeat of the same batch is stable.
Map<String, dynamic>? mergeLatestWins({
  Map<String, dynamic>? local,
  Map<String, dynamic>? remote,
}) {
  if (local == null) return remote;
  if (remote == null) return local;
  final DateTime? localTime = parseSyncTime(local['client_updated_at']);
  final DateTime? remoteTime = parseSyncTime(remote['client_updated_at']);
  if (localTime == null) return remote;
  if (remoteTime == null) return local;
  return remoteTime.isBefore(localTime) ? local : remote;
}

/// Older cloud copy must not replace a local row that waits in the outbox.
bool shouldApplyRemote({
  required Map<String, dynamic> local,
  required Map<String, dynamic> remote,
  required bool localPending,
}) {
  final DateTime? localTime = parseSyncTime(local['client_updated_at']);
  final DateTime? remoteTime = parseSyncTime(remote['client_updated_at']);
  if (localTime == null) return true;
  if (remoteTime == null) return false;
  if (remoteTime.isAfter(localTime)) return true;
  if (remoteTime.isBefore(localTime)) return !localPending;
  return true;
}

int compareChapterIds(String a, String b) {
  final double? left = double.tryParse(a);
  final double? right = double.tryParse(b);
  if (left != null && right != null) {
    final int order = left.compareTo(right);
    if (order != 0) return order;
  }
  return a.compareTo(b);
}

/// Read chapters always merge by union, never by replacement.
List<String> mergeChapterIds(Iterable<String> local, Iterable<String> remote) {
  final Set<String> all = <String>{
    for (final String item in local)
      if (item.isNotEmpty) item,
    for (final String item in remote)
      if (item.isNotEmpty) item,
  };
  final List<String> sorted = all.toList()..sort(compareChapterIds);
  return sorted;
}

List<String> readIdsOf(Map<String, dynamic>? row) {
  final Object? raw = row?['read_chapter_ids'];
  if (raw is List) {
    return <String>[
      for (final Object? item in raw)
        if (item != null) item.toString(),
    ];
  }
  if (raw is String && raw.isNotEmpty) {
    return raw.split(',').where((String item) => item.isNotEmpty).toList();
  }
  return <String>[];
}

/// Progress merge: latest place from the newer row, read chapters by union.
Map<String, dynamic> mergeProgressRows({
  required Map<String, dynamic> local,
  required Map<String, dynamic> remote,
}) {
  final DateTime? localTime = parseSyncTime(local['client_updated_at']);
  final DateTime? remoteTime = parseSyncTime(remote['client_updated_at']);
  final bool localIsNewer =
      localTime != null && (remoteTime == null || localTime.isAfter(remoteTime));
  final Map<String, dynamic> place = localIsNewer ? local : remote;
  final DateTime mergedTime = latestTime(localTime, remoteTime);
  return <String, dynamic>{
    ...place,
    'read_chapter_ids': mergeChapterIds(readIdsOf(local), readIdsOf(remote)),
    'client_updated_at': syncTimeText(mergedTime),
  };
}

int intOf(Object? value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;

/// Daily stats merge: highest value for each day wins.
Map<String, dynamic> mergeStatsRows({
  required Map<String, dynamic> local,
  required Map<String, dynamic> remote,
}) {
  final DateTime localTime =
      parseSyncTime(local['client_updated_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  final DateTime remoteTime =
      parseSyncTime(remote['client_updated_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  return <String, dynamic>{
    ...local,
    'seconds_read': intOf(local['seconds_read']) > intOf(remote['seconds_read'])
        ? intOf(local['seconds_read'])
        : intOf(remote['seconds_read']),
    'chapters_read': intOf(local['chapters_read']) > intOf(remote['chapters_read'])
        ? intOf(local['chapters_read'])
        : intOf(remote['chapters_read']),
    'client_updated_at': syncTimeText(latestTime(localTime, remoteTime)),
  };
}

/// Merges two keyed row sets for one table. Keys keep the same meaning as the
/// server primary key for each table.
Map<String, Map<String, dynamic>> mergeCollections({
  required SyncTable table,
  required Map<String, Map<String, dynamic>> local,
  required Map<String, Map<String, dynamic>> remote,
}) {
  final Set<String> keys = <String>{...local.keys, ...remote.keys};
  final Map<String, Map<String, dynamic>> merged =
      <String, Map<String, dynamic>>{};
  for (final String key in keys) {
    final Map<String, dynamic>? left = local[key];
    final Map<String, dynamic>? right = remote[key];
    if (left == null && right != null) {
      merged[key] = right;
      continue;
    }
    if (right == null && left != null) {
      merged[key] = left;
      continue;
    }
    if (left == null || right == null) continue;
    switch (table) {
      case SyncTable.readingProgress:
        merged[key] = mergeProgressRows(local: left, remote: right);
      case SyncTable.readingStatsDaily:
        merged[key] = mergeStatsRows(local: left, remote: right);
      case SyncTable.libraryEntries:
      case SyncTable.bookmarks:
      case SyncTable.readingHistory:
      case SyncTable.userSettings:
        merged[key] = mergeLatestWins(local: left, remote: right)!;
    }
  }
  return merged;
}

/// Resolves the first-login conflict window.
Map<String, Map<String, dynamic>> resolveInitialChoice({
  required SyncTable table,
  required SyncChoice choice,
  required Map<String, Map<String, dynamic>> local,
  required Map<String, Map<String, dynamic>> remote,
}) {
  switch (choice) {
    case SyncChoice.accountOnly:
      return Map<String, Map<String, dynamic>>.from(remote);
    case SyncChoice.deviceOnly:
      return Map<String, Map<String, dynamic>>.from(local);
    case SyncChoice.merge:
      return mergeCollections(table: table, local: local, remote: remote);
  }
}

/// Keeps only the newest [limit] history rows.
List<Map<String, dynamic>> trimHistoryRows(
  Iterable<Map<String, dynamic>> rows, {
  int limit = 200,
}) {
  final List<Map<String, dynamic>> sorted = rows.toList()
    ..sort((Map<String, dynamic> a, Map<String, dynamic> b) {
      final DateTime left =
          parseSyncTime(a['read_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final DateTime right =
          parseSyncTime(b['read_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final int order = right.compareTo(left);
      if (order != 0) return order;
      return (b['id'] ?? '').toString().compareTo((a['id'] ?? '').toString());
    });
  if (sorted.length <= limit) return sorted;
  return sorted.sublist(0, limit);
}
