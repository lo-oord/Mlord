import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/domain/source_ref.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../domain/download_models.dart';

/// One page row of the local download table.
class DownloadPageRow {
  const DownloadPageRow({
    required this.mangaId,
    required this.chapter,
    required this.index,
    required this.url,
    required this.path,
    required this.bytes,
    this.state = 'queued',
  });

  /// Composite key: `sourceId|mangaId`.
  final String mangaId;
  final double chapter;
  final int index;
  final String url;
  final String path;
  final int bytes;

  /// Row state in the local table: queued, done or failed.
  final String state;
}

/// SQLite store for the download queue, chapters, pages and work metadata.
///
/// Every row carries its `source_id`, so works of two sources with the same
/// local id never mix. Public keys are `sourceId|mangaId`.
class DownloadStore {
  DownloadStore();

  static const int _version = 3;
  static const String _legacySource = 'teamx';

  Database? _db;
  Directory? _root;

  final StreamController<DownloadSnapshot> _controller =
      StreamController<DownloadSnapshot>.broadcast();
  Timer? _emitTimer;
  bool _emitting = false;
  bool _emittingAgain = false;

  Stream<DownloadSnapshot> get stream => _controller.stream;

  Directory get root => _root!;

  Future<void> open() async {
    if (_db != null) return;
    final Directory support = await getApplicationSupportDirectory();
    _root = Directory(p.join(support.path, 'downloads'));
    if (!await _root!.exists()) await _root!.create(recursive: true);
    _db = await openDatabase(
      p.join(support.path, 'mlord_downloads.db'),
      version: _version,
      onCreate: (Database db, int version) async {
        await _createSchema(db);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        if (oldVersion < 2) await _migrateToSources(db);
        if (oldVersion == 2) await _addActionLabels(db);
      },
    );
    await emit();
  }

  Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE jobs(
        id TEXT PRIMARY KEY,
        source_id TEXT NOT NULL,
        manga_id TEXT NOT NULL,
        title TEXT NOT NULL,
        cover_path TEXT NOT NULL DEFAULT '',
        state TEXT NOT NULL,
        error TEXT,
        created_at INTEGER NOT NULL,
        notif_running TEXT NOT NULL DEFAULT '',
        notif_complete TEXT NOT NULL DEFAULT '',
        notif_error TEXT NOT NULL DEFAULT '',
        notif_pause TEXT NOT NULL DEFAULT '',
        notif_resume TEXT NOT NULL DEFAULT '',
        notif_cancel TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE chapters(
        source_id TEXT NOT NULL,
        manga_id TEXT NOT NULL,
        job_id TEXT NOT NULL,
        number REAL NOT NULL,
        title TEXT,
        state TEXT NOT NULL,
        page_count INTEGER NOT NULL DEFAULT 0,
        done_pages INTEGER NOT NULL DEFAULT 0,
        bytes INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY(source_id, manga_id, number)
      )
    ''');
    await db.execute('''
      CREATE TABLE pages(
        source_id TEXT NOT NULL,
        manga_id TEXT NOT NULL,
        chapter REAL NOT NULL,
        idx INTEGER NOT NULL,
        url TEXT NOT NULL,
        path TEXT NOT NULL,
        bytes INTEGER NOT NULL DEFAULT 0,
        state TEXT NOT NULL,
        PRIMARY KEY(source_id, manga_id, chapter, idx)
      )
    ''');
    await db.execute('''
      CREATE TABLE mangas(
        source_id TEXT NOT NULL,
        manga_id TEXT NOT NULL,
        data TEXT NOT NULL,
        cover_path TEXT NOT NULL DEFAULT '',
        updated_at INTEGER NOT NULL,
        PRIMARY KEY(source_id, manga_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX pages_state ON pages(state, source_id, manga_id, chapter)',
    );
  }

  /// Version 1 stored one source only: every old row belongs to the first
  /// source, so the migration fills the new column and keeps all data.
  Future<void> _migrateToSources(Database db) async {
    await db.transaction((Transaction txn) async {
      await txn.execute('DROP INDEX IF EXISTS pages_state');
      await txn.execute('ALTER TABLE jobs RENAME TO old_jobs');
      await txn.execute('ALTER TABLE chapters RENAME TO old_chapters');
      await txn.execute('ALTER TABLE pages RENAME TO old_pages');
      await txn.execute('ALTER TABLE mangas RENAME TO old_mangas');
      await _createSchema(txn);
      await txn.execute('''
        INSERT INTO jobs(id, source_id, manga_id, title, cover_path, state,
          error, created_at, notif_running, notif_complete, notif_error)
        SELECT id, '$_legacySource', manga_id, title, cover_path, state,
          error, created_at, notif_running, notif_complete, notif_error
        FROM old_jobs
      ''');
      await txn.execute('''
        INSERT INTO chapters(source_id, manga_id, job_id, number, title, state,
          page_count, done_pages, bytes)
        SELECT '$_legacySource', manga_id, job_id, number, title, state,
          page_count, done_pages, bytes
        FROM old_chapters
      ''');
      await txn.execute('''
        INSERT INTO pages(source_id, manga_id, chapter, idx, url, path, bytes,
          state)
        SELECT '$_legacySource', manga_id, chapter, idx, url, path, bytes, state
        FROM old_pages
      ''');
      await txn.execute('''
        INSERT INTO mangas(source_id, manga_id, data, cover_path, updated_at)
        SELECT '$_legacySource', manga_id, data, cover_path, updated_at
        FROM old_mangas
      ''');
      await txn.execute('DROP TABLE old_jobs');
      await txn.execute('DROP TABLE old_chapters');
      await txn.execute('DROP TABLE old_pages');
      await txn.execute('DROP TABLE old_mangas');
    });
  }

  /// Version 3 adds the localized notification action labels.
  Future<void> _addActionLabels(Database db) async {
    for (final String column in <String>[
      'notif_pause',
      'notif_resume',
      'notif_cancel',
    ]) {
      await db.execute(
        "ALTER TABLE jobs ADD COLUMN $column TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Database get _database {
    final Database? db = _db;
    if (db == null) throw StateError('Download store is not open');
    return db;
  }

  (String, String) _split(String key) {
    final MangaRef ref = MangaRef.fromKey(key);
    return (ref.sourceId.isEmpty ? _legacySource : ref.sourceId, ref.mangaId);
  }

  String _key(String sourceId, String mangaId) => mangaKey(sourceId, mangaId);

  // ============================== Jobs ==============================

  Future<String> createJob({
    required String mangaId,
    required String title,
    required String coverPath,
    required String notifRunning,
    required String notifComplete,
    required String notifError,
    String notifPause = '',
    String notifResume = '',
    String notifCancel = '',
  }) async {
    final (String sourceId, String localId) = _split(mangaId);
    final String id =
        'job-${DateTime.now().microsecondsSinceEpoch}-${localId.hashCode.abs()}';
    await _database.insert('jobs', <String, Object?>{
      'id': id,
      'source_id': sourceId,
      'manga_id': localId,
      'title': title,
      'cover_path': coverPath,
      'state': DownloadState.queued.name,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'notif_running': notifRunning,
      'notif_complete': notifComplete,
      'notif_error': notifError,
      'notif_pause': notifPause,
      'notif_resume': notifResume,
      'notif_cancel': notifCancel,
    });
    await emit();
    return id;
  }

  Future<Map<String, Object?>?> activeJob(String mangaId) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'jobs',
      where: 'source_id = ? AND manga_id = ? AND state IN (?,?,?,?)',
      whereArgs: <Object?>[
        sourceId,
        localId,
        DownloadState.queued.name,
        DownloadState.running.name,
        DownloadState.paused.name,
        DownloadState.waitingNetwork.name,
      ],
      limit: 1,
      orderBy: 'created_at ASC',
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> job(String id) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'jobs',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> setJobState(
    String id,
    DownloadState state, {
    String? error,
  }) async {
    await _database.update(
      'jobs',
      <String, Object?>{'state': state.name, 'error': error},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    await emit();
  }

  Future<void> updateJobNotification(
    String id, {
    required String running,
    required String complete,
    required String error,
  }) async {
    await _database.update(
      'jobs',
      <String, Object?>{
        'notif_running': running,
        'notif_complete': complete,
        'notif_error': error,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  // ============================ Chapters ============================

  Future<void> addChapter({
    required String jobId,
    required String mangaId,
    required double number,
    String? title,
    required int pageCount,
    required List<DownloadPageRow> pages,
  }) async {
    final (String sourceId, String localId) = _split(mangaId);
    await _database.insert('chapters', <String, Object?>{
      'source_id': sourceId,
      'manga_id': localId,
      'job_id': jobId,
      'number': number,
      'title': title,
      'state': ChapterDownloadState.queued.name,
      'page_count': pageCount,
      'done_pages': 0,
      'bytes': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    final Batch batch = _database.batch();
    for (final DownloadPageRow page in pages) {
      batch.insert('pages', <String, Object?>{
        'source_id': sourceId,
        'manga_id': localId,
        'chapter': number,
        'idx': page.index,
        'url': page.url,
        'path': page.path,
        'bytes': page.bytes,
        'state': 'queued',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await _database.rawDelete(
      'DELETE FROM jobs WHERE source_id = ? AND manga_id = ? AND id != ? '
      'AND state IN (?, ?) AND NOT EXISTS '
      '(SELECT 1 FROM chapters c WHERE c.job_id = jobs.id)',
      <Object?>[
        sourceId,
        localId,
        jobId,
        DownloadState.failed.name,
        DownloadState.partial.name,
      ],
    );
    await emit();
  }

  Future<void> setChapterState(
    String mangaId,
    double number,
    ChapterDownloadState state,
  ) async {
    final (String sourceId, String localId) = _split(mangaId);
    await _database.update(
      'chapters',
      <String, Object?>{'state': state.name},
      where: 'source_id = ? AND manga_id = ? AND number = ?',
      whereArgs: <Object?>[sourceId, localId, number],
    );
    await emit();
  }

  Future<void> markChapterProgress(
    String mangaId,
    double number, {
    required int donePages,
    required int bytes,
  }) async {
    final (String sourceId, String localId) = _split(mangaId);
    await _database.update(
      'chapters',
      <String, Object?>{'done_pages': donePages, 'bytes': bytes},
      where: 'source_id = ? AND manga_id = ? AND number = ?',
      whereArgs: <Object?>[sourceId, localId, number],
    );
    await emit();
  }

  Future<List<DownloadChapter>> chaptersOfJob(String jobId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'chapters',
      where: 'job_id = ?',
      whereArgs: <Object?>[jobId],
      orderBy: 'number ASC',
    );
    return <DownloadChapter>[
      for (final Map<String, Object?> row in rows)
        DownloadChapter(
          mangaId: _key(
            row['source_id']! as String,
            row['manga_id']! as String,
          ),
          number: (row['number']! as num).toDouble(),
          title: row['title'] as String?,
          state: ChapterDownloadState.values.firstWhere(
            (ChapterDownloadState value) => value.name == row['state'],
            orElse: () => ChapterDownloadState.queued,
          ),
          pageCount: (row['page_count']! as num).toInt(),
          donePages: (row['done_pages']! as num).toInt(),
          bytes: (row['bytes']! as num).toInt(),
        ),
    ];
  }

  Future<List<DownloadChapter>> activeChapters(String jobId) async {
    final List<DownloadChapter> chapters = await chaptersOfJob(jobId);
    return chapters
        .where(
          (DownloadChapter c) =>
              c.state == ChapterDownloadState.queued ||
              c.state == ChapterDownloadState.running,
        )
        .toList(growable: false);
  }

  Future<DownloadChapter?> startNextChapter(String jobId) async {
    final List<DownloadChapter> chapters = await activeChapters(jobId);
    final List<DownloadChapter> queued = chapters
        .where((DownloadChapter c) => c.state == ChapterDownloadState.queued)
        .toList(growable: false);
    if (queued.isEmpty) return null;
    final DownloadChapter next = queued.first;
    final (String sourceId, String localId) = _split(next.mangaId);
    await _database.update(
      'chapters',
      <String, Object?>{'state': ChapterDownloadState.running.name},
      where: 'source_id = ? AND manga_id = ? AND number = ?',
      whereArgs: <Object?>[sourceId, localId, next.number],
    );
    await emit();
    return next;
  }

  Future<bool> allChaptersFinished(String jobId) async {
    final List<DownloadChapter> chapters = await chaptersOfJob(jobId);
    if (chapters.isEmpty) return true;
    return chapters.every(
      (DownloadChapter c) =>
          c.state == ChapterDownloadState.completed ||
          c.state == ChapterDownloadState.failed,
    );
  }

  // ============================== Pages ==============================

  Future<List<DownloadPageRow>> queuedPages(
    String mangaId,
    double chapter,
  ) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      where: 'source_id = ? AND manga_id = ? AND chapter = ? AND state != ?',
      whereArgs: <Object?>[sourceId, localId, chapter, 'done'],
      orderBy: 'idx ASC',
    );
    return _pageRows(rows, sourceId, localId);
  }

  Future<void> markPageDone(
    String mangaId,
    double chapter,
    int index,
    int bytes,
  ) async {
    final (String sourceId, String localId) = _split(mangaId);
    await _database.update(
      'pages',
      <String, Object?>{'state': 'done', 'bytes': bytes},
      where: 'source_id = ? AND manga_id = ? AND chapter = ? AND idx = ?',
      whereArgs: <Object?>[sourceId, localId, chapter, index],
    );
  }

  Future<void> markPageFailed(String mangaId, double chapter, int index) async {
    final (String sourceId, String localId) = _split(mangaId);
    await _database.update(
      'pages',
      <String, Object?>{'state': 'failed'},
      where: 'source_id = ? AND manga_id = ? AND chapter = ? AND idx = ?',
      whereArgs: <Object?>[sourceId, localId, chapter, index],
    );
  }

  Future<void> resetFailedPages(String mangaId, double chapter) async {
    final (String sourceId, String localId) = _split(mangaId);
    await _database.update(
      'pages',
      <String, Object?>{'state': 'queued'},
      where:
          'source_id = ? AND manga_id = ? AND chapter = ? AND state = ?',
      whereArgs: <Object?>[sourceId, localId, chapter, 'failed'],
    );
  }

  Future<void> markPageQueued(
    String mangaId,
    double chapter,
    int index,
  ) async {
    final (String sourceId, String localId) = _split(mangaId);
    await _database.update(
      'pages',
      <String, Object?>{'state': 'queued', 'bytes': 0},
      where: 'source_id = ? AND manga_id = ? AND chapter = ? AND idx = ?',
      whereArgs: <Object?>[sourceId, localId, chapter, index],
    );
  }

  Future<DownloadPageRow?> page(
    String mangaId,
    double chapter,
    int index,
  ) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      where: 'source_id = ? AND manga_id = ? AND chapter = ? AND idx = ?',
      whereArgs: <Object?>[sourceId, localId, chapter, index],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _pageRows(rows, sourceId, localId).first;
  }

  /// Replaces the page list of a chapter with fresh URLs from the source.
  /// Pages already on disk stay untouched so a retry never loses progress.
  Future<void> refreshChapterPages({
    required String mangaId,
    required double chapter,
    required List<DownloadPageRow> pages,
  }) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> existing = await _database.query(
      'pages',
      columns: <String>['idx', 'state'],
      where: 'source_id = ? AND manga_id = ? AND chapter = ?',
      whereArgs: <Object?>[sourceId, localId, chapter],
    );
    final Set<int> existingIndexes = <int>{};
    int doneCount = 0;
    for (final Map<String, Object?> row in existing) {
      final int index = (row['idx']! as num).toInt();
      existingIndexes.add(index);
      if (row['state'] == 'done') doneCount++;
    }
    final Batch batch = _database.batch();
    final Set<int> freshIndexes = <int>{};
    for (final DownloadPageRow page in pages) {
      freshIndexes.add(page.index);
      if (existingIndexes.contains(page.index)) {
        batch.update(
          'pages',
          <String, Object?>{
            'url': page.url,
            'path': page.path,
            'state': 'queued',
            'bytes': 0,
          },
          where:
              'source_id = ? AND manga_id = ? AND chapter = ? AND idx = ? '
              "AND state != 'done'",
          whereArgs: <Object?>[sourceId, localId, chapter, page.index],
        );
      } else {
        batch.insert('pages', <String, Object?>{
          'source_id': sourceId,
          'manga_id': localId,
          'chapter': chapter,
          'idx': page.index,
          'url': page.url,
          'path': page.path,
          'bytes': 0,
          'state': 'queued',
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }
    for (final int index in existingIndexes) {
      if (freshIndexes.contains(index)) continue;
      batch.delete(
        'pages',
        where:
            'source_id = ? AND manga_id = ? AND chapter = ? AND idx = ? '
            "AND state != 'done'",
        whereArgs: <Object?>[sourceId, localId, chapter, index],
      );
    }
    final int pageCount = pages.length > doneCount ? pages.length : doneCount;
    batch.update(
      'chapters',
      <String, Object?>{'page_count': pageCount},
      where: 'source_id = ? AND manga_id = ? AND number = ?',
      whereArgs: <Object?>[sourceId, localId, chapter],
    );
    await batch.commit(noResult: true);
    await emit();
  }

  Future<List<DownloadPageRow>> pagesOfChapter(
    String mangaId,
    double chapter,
  ) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      where: 'source_id = ? AND manga_id = ? AND chapter = ?',
      whereArgs: <Object?>[sourceId, localId, chapter],
      orderBy: 'idx ASC',
    );
    return _pageRows(rows, sourceId, localId);
  }

  List<DownloadPageRow> _pageRows(
    List<Map<String, Object?>> rows,
    String sourceId,
    String localId,
  ) {
    return <DownloadPageRow>[
      for (final Map<String, Object?> row in rows)
        DownloadPageRow(
          mangaId: _key(sourceId, localId),
          chapter: (row['chapter']! as num).toDouble(),
          index: (row['idx']! as num).toInt(),
          url: row['url']! as String,
          path: row['path']! as String,
          bytes: (row['bytes']! as num).toInt(),
          state: row['state'] as String? ?? 'queued',
        ),
    ];
  }

  Future<int> donePages(String mangaId, double chapter) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'SELECT COUNT(*) AS c FROM pages '
      'WHERE source_id = ? AND manga_id = ? AND chapter = ? AND state = ?',
      <Object?>[sourceId, localId, chapter, 'done'],
    );
    return (rows.first['c']! as num).toInt();
  }

  Future<(int, int)> chapterBytes(String mangaId, double chapter) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'SELECT COUNT(*) AS c, COALESCE(SUM(bytes), 0) AS b FROM pages '
      'WHERE source_id = ? AND manga_id = ? AND chapter = ? AND state = ?',
      <Object?>[sourceId, localId, chapter, 'done'],
    );
    return (
      (rows.first['c']! as num).toInt(),
      (rows.first['b']! as num).toInt(),
    );
  }

  // ============================= Mangas =============================

  Future<void> saveManga(
    MangaDetails details,
    String sourceId, {
    String coverPath = '',
  }) async {
    await _database.insert('mangas', <String, Object?>{
      'source_id': sourceId,
      'manga_id': details.id,
      'data': jsonEncode(_detailsJson(details)),
      'cover_path': coverPath,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<MangaDetails?> readManga(String mangaId) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'mangas',
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final String raw = rows.first['data']! as String;
    final Map<String, Object?> json = (jsonDecode(raw) as Map<String, dynamic>)
        .cast<String, Object?>();
    return _detailsFromJson(json);
  }

  Future<String?> coverOf(String mangaId) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'mangas',
      columns: <String>['cover_path'],
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final String? path = rows.first['cover_path'] as String?;
    return path == null || path.isEmpty ? null : path;
  }

  Future<Set<double>> downloadedChapters(String mangaId) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'chapters',
      columns: <String>['number'],
      where: 'source_id = ? AND manga_id = ? AND state = ?',
      whereArgs: <Object?>[
        sourceId,
        localId,
        ChapterDownloadState.completed.name,
      ],
    );
    return <double>{
      for (final Map<String, Object?> row in rows)
        (row['number']! as num).toDouble(),
    };
  }

  Future<Set<double>> chaptersInWork(String mangaId) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'chapters',
      columns: <String>['number'],
      where: 'source_id = ? AND manga_id = ? AND state IN (?,?)',
      whereArgs: <Object?>[
        sourceId,
        localId,
        ChapterDownloadState.queued.name,
        ChapterDownloadState.running.name,
      ],
    );
    return <double>{
      for (final Map<String, Object?> row in rows)
        (row['number']! as num).toDouble(),
    };
  }

  // ============================== Delete ==============================

  Future<List<String>> deleteChapter(String mangaId, double chapter) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      columns: <String>['path'],
      where: 'source_id = ? AND manga_id = ? AND chapter = ?',
      whereArgs: <Object?>[sourceId, localId, chapter],
    );
    await _database.delete(
      'pages',
      where: 'source_id = ? AND manga_id = ? AND chapter = ?',
      whereArgs: <Object?>[sourceId, localId, chapter],
    );
    await _database.delete(
      'chapters',
      where: 'source_id = ? AND manga_id = ? AND number = ?',
      whereArgs: <Object?>[sourceId, localId, chapter],
    );
    await _cleanupMangaIfEmpty(mangaId);
    await emit();
    return <String>[
      for (final Map<String, Object?> row in rows) row['path']! as String,
    ];
  }

  Future<List<String>> deleteManga(String mangaId) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      columns: <String>['path'],
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
    );
    final List<Map<String, Object?>> jobs = await _database.query(
      'jobs',
      columns: <String>['id'],
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
    );
    await _database.delete(
      'pages',
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
    );
    await _database.delete(
      'chapters',
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
    );
    await _database.delete(
      'jobs',
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
    );
    await _database.delete(
      'mangas',
      where: 'source_id = ? AND manga_id = ?',
      whereArgs: <Object?>[sourceId, localId],
    );
    await emit();
    return <String>[
      for (final Map<String, Object?> row in rows) row['path']! as String,
      if (jobs.isNotEmpty) p.join(root.path, 'covers'),
    ];
  }

  Future<List<String>> deleteAllFinished() async {
    final List<Map<String, Object?>> jobs = await _database.query(
      'jobs',
      where: 'state IN (?,?,?)',
      whereArgs: <Object?>[
        DownloadState.completed.name,
        DownloadState.partial.name,
        DownloadState.canceled.name,
      ],
    );
    final List<String> mangas = <String>{
      for (final Map<String, Object?> job in jobs)
        _key(job['source_id']! as String, job['manga_id']! as String),
    }.toList(growable: false);
    final Set<String> paths = <String>{};
    for (final String mangaId in mangas) {
      paths.addAll(await deleteManga(mangaId));
    }
    return paths.toList(growable: false);
  }

  Future<void> deleteJob(String jobId) async {
    final Map<String, Object?>? row = await job(jobId);
    if (row == null) return;
    final String mangaId = _key(
      row['source_id']! as String,
      row['manga_id']! as String,
    );
    final (String sourceId, String localId) = _split(mangaId);
    final List<DownloadChapter> chapters = await chaptersOfJob(jobId);
    for (final DownloadChapter chapter in chapters) {
      if (chapter.state != ChapterDownloadState.completed) {
        await _database.delete(
          'pages',
          where:
              'source_id = ? AND manga_id = ? AND chapter = ? AND state != ?',
          whereArgs: <Object?>[sourceId, localId, chapter.number, 'done'],
        );
        await _database.delete(
          'chapters',
          where:
              'source_id = ? AND manga_id = ? AND number = ? AND state != ?',
          whereArgs: <Object?>[
            sourceId,
            localId,
            chapter.number,
            ChapterDownloadState.completed.name,
          ],
        );
      }
    }
    await _database.delete(
      'jobs',
      where: 'id = ?',
      whereArgs: <Object?>[jobId],
    );
    await _cleanupMangaIfEmpty(mangaId);
    await emit();
  }

  Future<void> _cleanupMangaIfEmpty(String mangaId) async {
    final (String sourceId, String localId) = _split(mangaId);
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'SELECT COUNT(*) AS c FROM chapters '
      'WHERE source_id = ? AND manga_id = ? AND state = ?',
      <Object?>[sourceId, localId, ChapterDownloadState.completed.name],
    );
    if ((rows.first['c']! as num).toInt() == 0) {
      await _database.delete(
        'jobs',
        where: 'source_id = ? AND manga_id = ? AND state IN (?,?)',
        whereArgs: <Object?>[
          sourceId,
          localId,
          DownloadState.completed.name,
          DownloadState.partial.name,
        ],
      );
      await _database.delete(
        'mangas',
        where: 'source_id = ? AND manga_id = ?',
        whereArgs: <Object?>[sourceId, localId],
      );
    }
  }

  // ============================= Snapshot =============================

  Future<DownloadSnapshot> snapshot() async {
    final List<Map<String, Object?>> jobRows = await _database.query(
      'jobs',
      orderBy: 'created_at DESC',
    );
    final List<DownloadJob> jobs = <DownloadJob>[];
    for (final Map<String, Object?> row in jobRows) {
      final String id = row['id']! as String;
      jobs.add(
        DownloadJob(
          id: id,
          mangaId: _key(
            row['source_id']! as String,
            row['manga_id']! as String,
          ),
          title: row['title']! as String,
          coverPath: (row['cover_path'] as String?) ?? '',
          state: DownloadState.values.firstWhere(
            (DownloadState value) => value.name == row['state'],
            orElse: () => DownloadState.queued,
          ),
          chapters: await chaptersOfJob(id),
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            (row['created_at']! as num).toInt(),
          ),
          error: row['error'] as String?,
        ),
      );
    }

    final List<Map<String, Object?>> downloadedRows = await _database.rawQuery(
      'SELECT c.source_id AS source_id, c.manga_id AS manga_id, '
      'COUNT(*) AS chapters, COALESCE(SUM(c.bytes), 0) AS bytes, '
      'MAX(c.rowid) AS last FROM chapters c WHERE c.state = ? '
      'GROUP BY c.source_id, c.manga_id',
      <Object?>[ChapterDownloadState.completed.name],
    );
    final List<DownloadedManga> downloaded = <DownloadedManga>[];
    for (final Map<String, Object?> row in downloadedRows) {
      final String sourceId = row['source_id']! as String;
      final String localId = row['manga_id']! as String;
      final String mangaId = _key(sourceId, localId);
      String title = localId;
      String cover = '';
      final List<Map<String, Object?>> mangaRows = await _database.query(
        'mangas',
        columns: <String>['data', 'cover_path', 'updated_at'],
        where: 'source_id = ? AND manga_id = ?',
        whereArgs: <Object?>[sourceId, localId],
        limit: 1,
      );
      int updated = 0;
      if (mangaRows.isNotEmpty) {
        final Map<String, Object?> m = mangaRows.first;
        cover = (m['cover_path'] as String?) ?? '';
        updated = (m['updated_at']! as num).toInt();
        try {
          final Map<String, Object?> data = (jsonDecode(
            m['data']! as String,
          ) as Map<String, dynamic>).cast<String, Object?>();
          title = data['title'] as String? ?? title;
        } on FormatException {
          // Keep the id as the title when the stored row is unreadable.
        }
      }
      downloaded.add(
        DownloadedManga(
          mangaId: mangaId,
          title: title,
          coverPath: cover,
          chapterCount: (row['chapters']! as num).toInt(),
          bytes: (row['bytes']! as num).toInt(),
          updatedAt: updated == 0
              ? DateTime.now()
              : DateTime.fromMillisecondsSinceEpoch(updated),
        ),
      );
    }
    downloaded.sort(
      (DownloadedManga a, DownloadedManga b) =>
          b.updatedAt.compareTo(a.updatedAt),
    );
    return DownloadSnapshot(jobs: jobs, downloaded: downloaded);
  }

  Future<void> emit() async {
    if (_emitting) {
      _emittingAgain = true;
      return;
    }
    _emitTimer?.cancel();
    _emitTimer = Timer(const Duration(milliseconds: 60), () {
      unawaited(_emitNow());
    });
  }

  Future<void> _emitNow() async {
    if (_controller.isClosed) return;
    _emitting = true;
    try {
      _controller.add(await snapshot());
    } finally {
      _emitting = false;
      if (_emittingAgain) {
        _emittingAgain = false;
        unawaited(_emitNow());
      }
    }
  }

  Future<void> close() async {
    _emitTimer?.cancel();
    await _controller.close();
    await _db?.close();
    _db = null;
  }

  Map<String, Object?> _detailsJson(MangaDetails details) {
    return <String, Object?>{
      'id': details.id,
      'title': details.title,
      'alternativeTitle': details.alternativeTitle,
      'coverUrl': details.coverUrl,
      'backgroundUrl': details.backgroundUrl,
      'rating': details.rating,
      'releaseYear': details.releaseYear,
      'status': details.status.name,
      'genres': details.genres,
      'description': details.description,
      'author': details.author,
      'artist': details.artist,
      'publisher': details.publisher,
      'chapters': <Object?>[
        for (final MangaChapter chapter in details.chapters)
          <String, Object?>{
            'number': chapter.number,
            'title': chapter.title,
            'publishedAt': chapter.publishedAt?.millisecondsSinceEpoch,
          },
      ],
    };
  }

  MangaDetails _detailsFromJson(Map<String, Object?> json) {
    return MangaDetails(
      id: json['id']! as String,
      title: json['title']! as String,
      alternativeTitle: json['alternativeTitle'] as String? ?? '',
      coverUrl: json['coverUrl'] as String? ?? '',
      backgroundUrl: json['backgroundUrl'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      releaseYear: (json['releaseYear'] as num?)?.toInt() ?? 0,
      status: MangaStatus.values.firstWhere(
        (MangaStatus value) => value.name == json['status'],
        orElse: () => MangaStatus.ongoing,
      ),
      genres: <String>[
        for (final Object? value
            in (json['genres'] as List<dynamic>? ?? const <dynamic>[]))
          if (value is String) value,
      ],
      description: json['description'] as String? ?? '',
      author: json['author'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      publisher: json['publisher'] as String? ?? '',
      chapters: <MangaChapter>[
        for (final Object? value
            in (json['chapters'] as List<dynamic>? ?? const <dynamic>[]))
          if (value is Map)
            MangaChapter(
              number: (value['number'] as num?)?.toDouble() ?? 0,
              title: value['title'] as String?,
              publishedAt: value['publishedAt'] == null
                  ? null
                  : DateTime.fromMillisecondsSinceEpoch(
                      (value['publishedAt']! as num).toInt(),
                    ),
            ),
      ],
    );
  }
}
