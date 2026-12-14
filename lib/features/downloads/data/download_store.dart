import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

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
  });

  final String mangaId;
  final double chapter;
  final int index;
  final String url;
  final String path;
  final int bytes;
}

/// SQLite store for the download queue, chapters, pages and work metadata.
///
/// It owns the single [DownloadSnapshot] stream the UI listens to, so the
/// screen and the system notification always read the same numbers.
class DownloadStore {
  DownloadStore();

  static const int _version = 1;

  Database? _db;
  Directory? _root;

  final StreamController<DownloadSnapshot> _controller =
      StreamController<DownloadSnapshot>.broadcast();
  Timer? _emitTimer;
  bool _emitting = false;

  Stream<DownloadSnapshot> get stream => _controller.stream;

  /// Root folder under the private app support directory.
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
        await db.execute('''
          CREATE TABLE jobs(
            id TEXT PRIMARY KEY,
            manga_id TEXT NOT NULL,
            title TEXT NOT NULL,
            cover_path TEXT NOT NULL DEFAULT '',
            state TEXT NOT NULL,
            error TEXT,
            created_at INTEGER NOT NULL,
            notif_running TEXT NOT NULL DEFAULT '',
            notif_complete TEXT NOT NULL DEFAULT '',
            notif_error TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute('''
          CREATE TABLE chapters(
            job_id TEXT NOT NULL,
            manga_id TEXT NOT NULL,
            number REAL NOT NULL,
            title TEXT,
            state TEXT NOT NULL,
            page_count INTEGER NOT NULL DEFAULT 0,
            done_pages INTEGER NOT NULL DEFAULT 0,
            bytes INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY(manga_id, number)
          )
        ''');
        await db.execute('''
          CREATE TABLE pages(
            manga_id TEXT NOT NULL,
            chapter REAL NOT NULL,
            idx INTEGER NOT NULL,
            url TEXT NOT NULL,
            path TEXT NOT NULL,
            bytes INTEGER NOT NULL DEFAULT 0,
            state TEXT NOT NULL,
            PRIMARY KEY(manga_id, chapter, idx)
          )
        ''');
        await db.execute('''
          CREATE TABLE mangas(
            manga_id TEXT PRIMARY KEY,
            data TEXT NOT NULL,
            cover_path TEXT NOT NULL DEFAULT '',
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX pages_state ON pages(state, manga_id, chapter)',
        );
      },
    );
    await emit();
  }

  Database get _database {
    final Database? db = _db;
    if (db == null) throw StateError('Download store is not open');
    return db;
  }

  // ============================== Jobs ==============================

  Future<String> createJob({
    required String mangaId,
    required String title,
    required String coverPath,
    required String notifRunning,
    required String notifComplete,
    required String notifError,
  }) async {
    final String id =
        'job-${DateTime.now().microsecondsSinceEpoch}-${mangaId.hashCode.abs()}';
    await _database.insert('jobs', <String, Object?>{
      'id': id,
      'manga_id': mangaId,
      'title': title,
      'cover_path': coverPath,
      'state': DownloadState.queued.name,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'notif_running': notifRunning,
      'notif_complete': notifComplete,
      'notif_error': notifError,
    });
    await emit();
    return id;
  }

  Future<Map<String, Object?>?> activeJob(String mangaId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'jobs',
      where: 'manga_id = ? AND state IN (?,?,?,?)',
      whereArgs: <Object?>[
        mangaId,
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
    await _database.insert('chapters', <String, Object?>{
      'job_id': jobId,
      'manga_id': mangaId,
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
        'manga_id': mangaId,
        'chapter': number,
        'idx': page.index,
        'url': page.url,
        'path': page.path,
        'bytes': page.bytes,
        'state': 'queued',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await emit();
  }

  Future<void> setChapterState(
    String mangaId,
    double number,
    ChapterDownloadState state,
  ) async {
    await _database.update(
      'chapters',
      <String, Object?>{'state': state.name},
      where: 'manga_id = ? AND number = ?',
      whereArgs: <Object?>[mangaId, number],
    );
    await emit();
  }

  Future<void> markChapterProgress(
    String mangaId,
    double number, {
    required int donePages,
    required int bytes,
  }) async {
    await _database.update(
      'chapters',
      <String, Object?>{'done_pages': donePages, 'bytes': bytes},
      where: 'manga_id = ? AND number = ?',
      whereArgs: <Object?>[mangaId, number],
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
          mangaId: row['manga_id']! as String,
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

  /// Marks the next queued chapter as running.
  Future<DownloadChapter?> startNextChapter(String jobId) async {
    final List<DownloadChapter> chapters = await activeChapters(jobId);
    final List<DownloadChapter> queued = chapters
        .where((DownloadChapter c) => c.state == ChapterDownloadState.queued)
        .toList(growable: false);
    if (queued.isEmpty) return null;
    final DownloadChapter next = queued.first;
    await _database.update(
      'chapters',
      <String, Object?>{'state': ChapterDownloadState.running.name},
      where: 'manga_id = ? AND number = ?',
      whereArgs: <Object?>[next.mangaId, next.number],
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
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      where: 'manga_id = ? AND chapter = ? AND state != ?',
      whereArgs: <Object?>[mangaId, chapter, 'done'],
      orderBy: 'idx ASC',
    );
    return <DownloadPageRow>[
      for (final Map<String, Object?> row in rows)
        DownloadPageRow(
          mangaId: row['manga_id']! as String,
          chapter: (row['chapter']! as num).toDouble(),
          index: (row['idx']! as num).toInt(),
          url: row['url']! as String,
          path: row['path']! as String,
          bytes: (row['bytes']! as num).toInt(),
        ),
    ];
  }

  Future<void> markPageDone(
    String mangaId,
    double chapter,
    int index,
    int bytes,
  ) async {
    await _database.update(
      'pages',
      <String, Object?>{'state': 'done', 'bytes': bytes},
      where: 'manga_id = ? AND chapter = ? AND idx = ?',
      whereArgs: <Object?>[mangaId, chapter, index],
    );
  }

  Future<void> markPageFailed(String mangaId, double chapter, int index) async {
    await _database.update(
      'pages',
      <String, Object?>{'state': 'failed'},
      where: 'manga_id = ? AND chapter = ? AND idx = ?',
      whereArgs: <Object?>[mangaId, chapter, index],
    );
  }

  Future<void> resetFailedPages(String mangaId, double chapter) async {
    await _database.update(
      'pages',
      <String, Object?>{'state': 'queued'},
      where: 'manga_id = ? AND chapter = ? AND state = ?',
      whereArgs: <Object?>[mangaId, chapter, 'failed'],
    );
  }

  Future<List<DownloadPageRow>> pagesOfChapter(
    String mangaId,
    double chapter,
  ) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      where: 'manga_id = ? AND chapter = ?',
      whereArgs: <Object?>[mangaId, chapter],
      orderBy: 'idx ASC',
    );
    return <DownloadPageRow>[
      for (final Map<String, Object?> row in rows)
        DownloadPageRow(
          mangaId: row['manga_id']! as String,
          chapter: (row['chapter']! as num).toDouble(),
          index: (row['idx']! as num).toInt(),
          url: row['url']! as String,
          path: row['path']! as String,
          bytes: (row['bytes']! as num).toInt(),
        ),
    ];
  }

  Future<int> donePages(String mangaId, double chapter) async {
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'SELECT COUNT(*) AS c, COALESCE(SUM(bytes), 0) AS b FROM pages '
      'WHERE manga_id = ? AND chapter = ? AND state = ?',
      <Object?>[mangaId, chapter, 'done'],
    );
    return (rows.first['c']! as num).toInt();
  }

  Future<(int, int)> chapterBytes(String mangaId, double chapter) async {
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'SELECT COUNT(*) AS c, COALESCE(SUM(bytes), 0) AS b FROM pages '
      'WHERE manga_id = ? AND chapter = ? AND state = ?',
      <Object?>[mangaId, chapter, 'done'],
    );
    return (
      (rows.first['c']! as num).toInt(),
      (rows.first['b']! as num).toInt(),
    );
  }

  // ============================= Mangas =============================

  Future<void> saveManga(MangaDetails details, {String coverPath = ''}) async {
    await _database.insert('mangas', <String, Object?>{
      'manga_id': details.id,
      'data': jsonEncode(_detailsJson(details)),
      'cover_path': coverPath,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<MangaDetails?> readManga(String mangaId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'mangas',
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final String raw = rows.first['data']! as String;
    final Map<String, Object?> json = (jsonDecode(raw) as Map<String, dynamic>)
        .cast<String, Object?>();
    return _detailsFromJson(json);
  }

  Future<String?> coverOf(String mangaId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'mangas',
      columns: <String>['cover_path'],
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final String? path = rows.first['cover_path'] as String?;
    return path == null || path.isEmpty ? null : path;
  }

  Future<Set<double>> downloadedChapters(String mangaId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'chapters',
      columns: <String>['number'],
      where: 'manga_id = ? AND state = ?',
      whereArgs: <Object?>[mangaId, ChapterDownloadState.completed.name],
    );
    return <double>{
      for (final Map<String, Object?> row in rows)
        (row['number']! as num).toDouble(),
    };
  }

  Future<Set<double>> chaptersInWork(String mangaId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'chapters',
      columns: <String>['number'],
      where: 'manga_id = ? AND state IN (?,?)',
      whereArgs: <Object?>[
        mangaId,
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
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      columns: <String>['path'],
      where: 'manga_id = ? AND chapter = ?',
      whereArgs: <Object?>[mangaId, chapter],
    );
    await _database.delete(
      'pages',
      where: 'manga_id = ? AND chapter = ?',
      whereArgs: <Object?>[mangaId, chapter],
    );
    await _database.delete(
      'chapters',
      where: 'manga_id = ? AND number = ?',
      whereArgs: <Object?>[mangaId, chapter],
    );
    await _cleanupMangaIfEmpty(mangaId);
    await emit();
    return <String>[
      for (final Map<String, Object?> row in rows) row['path']! as String,
    ];
  }

  Future<List<String>> deleteManga(String mangaId) async {
    final List<Map<String, Object?>> rows = await _database.query(
      'pages',
      columns: <String>['path'],
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
    );
    final List<Map<String, Object?>> jobs = await _database.query(
      'jobs',
      columns: <String>['id'],
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
    );
    await _database.delete(
      'pages',
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
    );
    await _database.delete(
      'chapters',
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
    );
    await _database.delete(
      'jobs',
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
    );
    await _database.delete(
      'mangas',
      where: 'manga_id = ?',
      whereArgs: <Object?>[mangaId],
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
      for (final Map<String, Object?> job in jobs) job['manga_id']! as String,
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
    final String mangaId = row['manga_id']! as String;
    final List<DownloadChapter> chapters = await chaptersOfJob(jobId);
    for (final DownloadChapter chapter in chapters) {
      if (chapter.state != ChapterDownloadState.completed) {
        await _database.delete(
          'pages',
          where: 'manga_id = ? AND chapter = ? AND state != ?',
          whereArgs: <Object?>[mangaId, chapter.number, 'done'],
        );
        await _database.delete(
          'chapters',
          where: 'manga_id = ? AND number = ? AND state != ?',
          whereArgs: <Object?>[
            mangaId,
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
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'SELECT COUNT(*) AS c FROM chapters WHERE manga_id = ? AND state = ?',
      <Object?>[mangaId, ChapterDownloadState.completed.name],
    );
    if ((rows.first['c']! as num).toInt() == 0) {
      await _database.delete(
        'jobs',
        where: 'manga_id = ? AND state IN (?,?)',
        whereArgs: <Object?>[
          mangaId,
          DownloadState.completed.name,
          DownloadState.partial.name,
        ],
      );
      await _database.delete(
        'mangas',
        where: 'manga_id = ?',
        whereArgs: <Object?>[mangaId],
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
          mangaId: row['manga_id']! as String,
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
      'SELECT c.manga_id AS manga_id, COUNT(*) AS chapters, '
      'COALESCE(SUM(c.bytes), 0) AS bytes, MAX(c.rowid) AS last '
      'FROM chapters c WHERE c.state = ? GROUP BY c.manga_id',
      <Object?>[ChapterDownloadState.completed.name],
    );
    final List<DownloadedManga> downloaded = <DownloadedManga>[];
    for (final Map<String, Object?> row in downloadedRows) {
      final String mangaId = row['manga_id']! as String;
      String title = mangaId;
      String cover = '';
      final List<Map<String, Object?>> mangaRows = await _database.query(
        'mangas',
        columns: <String>['data', 'cover_path', 'updated_at'],
        where: 'manga_id = ?',
        whereArgs: <Object?>[mangaId],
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
    if (_emitting) return;
    _emitTimer?.cancel();
    _emitTimer = Timer(const Duration(milliseconds: 60), () async {
      if (_controller.isClosed) return;
      _emitting = true;
      try {
        _controller.add(await snapshot());
      } finally {
        _emitting = false;
      }
    });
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
        for (final chapter in details.chapters)
          <String, Object?>{
            'number': chapter.number,
            'title': chapter.title,
            'thumbnailUrl': chapter.thumbnailUrl,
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
              thumbnailUrl: value['thumbnailUrl'] as String?,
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
