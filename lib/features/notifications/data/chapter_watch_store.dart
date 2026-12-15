import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../manga_details/domain/manga_chapter.dart';
import '../domain/chapter_watch_state.dart';

/// Local table that remembers which chapters each library work already had.
///
/// The table lives in its own SQLite file, so the background isolate and the
/// app can both use it safely through the normal sqflite plugin.
class ChapterWatchStore {
  Database? _db;

  Future<void> open() async {
    if (_db != null) return;
    final Directory support = await getApplicationSupportDirectory();
    _db = await openDatabase(
      p.join(support.path, 'mlord_notifications.db'),
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE chapter_watch(
            source_id TEXT NOT NULL,
            manga_id TEXT NOT NULL,
            known_ids TEXT NOT NULL,
            highest REAL NOT NULL DEFAULT 0,
            last_checked_at INTEGER NOT NULL DEFAULT 0,
            notified_ids TEXT NOT NULL,
            PRIMARY KEY(source_id, manga_id)
          )
        ''');
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Database get _database {
    final Database? db = _db;
    if (db == null) throw StateError('ChapterWatchStore is not open');
    return db;
  }

  Future<ChapterWatchState?> read(String sourceId, String mangaId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'chapter_watch',
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, mangaId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  /// Records the current chapters without notifying, when this work has no
  /// saved state yet.
  Future<bool> seedIfAbsent({
    required String sourceId,
    required String mangaId,
    required List<MangaChapter> chapters,
  }) async {
    return _database.transaction((Transaction txn) async {
      final List<Map<String, Object?>> rows = await txn.query(
        'chapter_watch',
        where: 'source_id = ? AND manga_id = ?',
        whereArgs: <Object?>[sourceId, mangaId],
        limit: 1,
      );
      if (rows.isNotEmpty) return false;
      await _writeRow(txn, sourceId, mangaId, chapters, <String>{});
      return true;
    });
  }

  /// Compares the current chapters with the saved state in one transaction.
  ///
  /// Deciding and saving together makes a duplicate notification impossible
  /// even when the periodic worker and a foreground check overlap.
  Future<ChapterWatchOutcome> applyCheck({
    required String sourceId,
    required String mangaId,
    required List<MangaChapter> chapters,
    DateTime? now,
  }) async {
    final DateTime stamp = now ?? DateTime.now();
    return _database.transaction((Transaction txn) async {
      final List<Map<String, Object?>> rows = await txn.query(
        'chapter_watch',
        where: 'source_id = ? AND manga_id = ?',
        whereArgs: <Object?>[sourceId, mangaId],
        limit: 1,
      );
      if (rows.isEmpty) {
        await _writeRow(txn, sourceId, mangaId, chapters, <String>{});
        return const ChapterWatchOutcome(fresh: <MangaChapter>[], seeded: true);
      }

      final ChapterWatchState state = _fromRow(rows.first);
      final Set<String> currentIds = <String>{
        for (final MangaChapter chapter in chapters) chapterSignalId(chapter.number),
      };
      final List<MangaChapter> fresh = <MangaChapter>[];
      for (final MangaChapter chapter in chapters) {
        final String id = chapterSignalId(chapter.number);
        if (state.knownIds.contains(id) || state.notifiedIds.contains(id)) {
          continue;
        }
        final bool higher = chapter.number > state.highestChapter;
        final DateTime? date = chapter.publishedAt;
        final bool recent =
            date != null &&
            !date.isAfter(stamp.add(const Duration(days: 1))) &&
            stamp.difference(date) <= const Duration(days: 7);
        if (higher || recent) fresh.add(chapter);
      }
      fresh.sort(
        (MangaChapter a, MangaChapter b) => a.number.compareTo(b.number),
      );

      final Set<String> known = <String>{...state.knownIds, ...currentIds};
      final Set<String> notified = <String>{...state.notifiedIds};
      for (final MangaChapter chapter in fresh) {
        notified.add(chapterSignalId(chapter.number));
      }
      await _writeRow(
        txn,
        sourceId,
        mangaId,
        chapters,
        notified,
        knownOverride: known,
        lastCheckedAt: stamp,
      );
      return ChapterWatchOutcome(fresh: fresh, seeded: false);
    });
  }

  Future<void> _writeRow(
    DatabaseExecutor txn,
    String sourceId,
    String mangaId,
    List<MangaChapter> chapters,
    Set<String> notified, {
    Set<String>? knownOverride,
    DateTime? lastCheckedAt,
  }) async {
    final List<String> knownList = <String>[
      if (knownOverride != null)
        ...knownOverride
      else
        for (final MangaChapter chapter in chapters)
          chapterSignalId(chapter.number),
    ];
    final List<String> notifiedList = notified.toList(growable: false);
    double highest = 0;
    for (final MangaChapter chapter in chapters) {
      if (chapter.number > highest) highest = chapter.number;
    }
    await txn.insert('chapter_watch', <String, Object?>{
      'source_id': sourceId,
      'manga_id': mangaId,
      'known_ids': jsonEncode(_trim(knownList)),
      'highest': highest,
      'last_checked_at': (lastCheckedAt ?? DateTime.now()).millisecondsSinceEpoch,
      'notified_ids': jsonEncode(_trim(notifiedList)),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  List<String> _trim(List<String> ids) {
    if (ids.length <= 500) return ids;
    return ids.sublist(ids.length - 500);
  }

  ChapterWatchState _fromRow(Map<String, Object?> row) {
    return ChapterWatchState(
      knownIds: _decode(row['known_ids'] as String?),
      highestChapter: (row['highest'] as num?)?.toDouble() ?? 0,
      lastCheckedAt: DateTime.fromMillisecondsSinceEpoch(
        (row['last_checked_at'] as num?)?.toInt() ?? 0,
      ),
      notifiedIds: _decode(row['notified_ids'] as String?),
    );
  }

  Set<String> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final List<dynamic> data = jsonDecode(raw) as List<dynamic>;
      return <String>{
        for (final Object? value in data)
          if (value is String) value,
      };
    } on FormatException {
      return <String>{};
    }
  }
}
