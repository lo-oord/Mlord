import '../../../core/domain/manga_status.dart';
import '../../../core/domain/source_ref.dart';

import '../../library/domain/bookmark.dart';
import '../../library/domain/library_entry.dart';
import '../../library/domain/library_section.dart';
import '../../reader/domain/reader_progress.dart';
import '../../reader/domain/reading_history_item.dart';
import '../../reader/domain/reading_stats.dart';
import 'sync_merge.dart';

String chapterIdFromNumber(double number) {
  if (number == number.roundToDouble()) return number.toInt().toString();
  return number.toString();
}

double? chapterNumberFromId(String id) => double.tryParse(id);

String _categoryFromSection(LibrarySection section) {
  return switch (section) {
    LibrarySection.reading => 'reading',
    LibrarySection.later => 'later',
    LibrarySection.completed => 'completed',
    LibrarySection.planned => 'soon',
  };
}

LibrarySection _sectionFromCategory(String? category) {
  return switch (category) {
    'reading' => LibrarySection.reading,
    'completed' => LibrarySection.completed,
    'soon' => LibrarySection.planned,
    _ => LibrarySection.later,
  };
}

/// Server row for one library entry. Snapshot uses links and small text only,
/// never image bytes or device paths.
Map<String, dynamic> libraryRowFromEntry(
  String key,
  LibraryEntry entry,
  DateTime clientUpdatedAt, {
  DateTime? deletedAt,
}) {
  final MangaRef work = MangaRef.fromKey(key);
  final String sourceId = entry.sourceId.isNotEmpty ? entry.sourceId : work.sourceId;
  final String mangaId = entry.mangaId.isNotEmpty ? entry.mangaId : work.mangaId;
  return <String, dynamic>{
    'source_id': sourceId,
    'manga_id': mangaId,
    'category': _categoryFromSection(entry.section),
    'snapshot': <String, dynamic>{
      'title': entry.title.length > 300 ? entry.title.substring(0, 300) : entry.title,
      'coverUrl': entry.coverUrl.length > 1000
          ? entry.coverUrl.substring(0, 1000)
          : entry.coverUrl,
      'genres': entry.genres.take(12).toList(),
      'status': entry.status?.name,
      'releaseYear': entry.releaseYear,
      'rating': entry.rating,
      'latestChapter': entry.latestChapter,
      'chapterCount': entry.chapterCount,
    },
    'added_at': entry.addedAt.toUtc().toIso8601String(),
    'client_updated_at': syncTimeText(clientUpdatedAt),
    'deleted_at': deletedAt == null ? null : syncTimeText(deletedAt),
  };
}

/// Tombstone row for a locally removed library entry.
Map<String, dynamic> deletedLibraryRow(String key, DateTime deletedAt) {
  final MangaRef work = MangaRef.fromKey(key);
  return <String, dynamic>{
    'source_id': work.sourceId,
    'manga_id': work.mangaId,
    'category': 'later',
    'snapshot': <String, dynamic>{},
    'added_at': syncTimeText(deletedAt),
    'client_updated_at': syncTimeText(deletedAt),
    'deleted_at': syncTimeText(deletedAt),
  };
}

LibraryEntry libraryEntryFromRow(Map<String, dynamic> row) {
  final Map<String, dynamic> snapshot =
      row['snapshot'] is Map
          ? (row['snapshot'] as Map).cast<String, dynamic>()
          : <String, dynamic>{};
  final List<String> genres = <String>[
    for (final Object? item in (snapshot['genres'] as List<dynamic>? ?? const <dynamic>[]))
      if (item is String && item.isNotEmpty) item,
  ];
  final String? statusName = snapshot['status'] as String?;
  return LibraryEntry(
    mangaId: row['manga_id'] as String? ?? '',
    sourceId: row['source_id'] as String? ?? '',
    title: snapshot['title'] as String? ?? '',
    coverUrl: snapshot['coverUrl'] as String? ?? '',
    latestChapter: (snapshot['latestChapter'] as num?)?.toDouble() ?? 0,
    rating: (snapshot['rating'] as num?)?.toDouble() ?? 0,
    genres: genres,
    status: statusName == null
        ? null
        : MangaStatus.values
            .where((MangaStatus value) => value.name == statusName)
            .firstOrNull,
    releaseYear: (snapshot['releaseYear'] as num?)?.toInt(),
    chapterCount: (snapshot['chapterCount'] as num?)?.toInt() ?? 0,
    section: _sectionFromCategory(row['category'] as String?),
    addedAt: parseSyncTime(row['added_at']) ??
        parseSyncTime(row['client_updated_at']) ??
        DateTime.now().toUtc(),
  );
}

String workKeyFromRow(Map<String, dynamic> row) {
  return mangaKey(
    row['source_id'] as String? ?? '',
    row['manga_id'] as String? ?? '',
  );
}

Map<String, dynamic> progressRowFromLocal({
  required String key,
  required ReaderProgress? progress,
  required Set<double> readChapters,
  required DateTime clientUpdatedAt,
}) {
  final MangaRef work = MangaRef.fromKey(key);
  final List<String> ids = <String>[
    for (final double chapter in readChapters) chapterIdFromNumber(chapter),
  ]..sort(compareChapterIds);
  return <String, dynamic>{
    'source_id': work.sourceId,
    'manga_id': work.mangaId,
    'last_chapter_id':
        progress == null ? null : chapterIdFromNumber(progress.chapter),
    'last_chapter_number': progress?.chapter,
    'last_page': progress?.page ?? 0,
    'scroll_fraction': (progress?.progress ?? 0).clamp(0, 1).toDouble(),
    'read_chapter_ids': ids,
    'client_updated_at': syncTimeText(clientUpdatedAt),
  };
}

Set<double> readChaptersFromRow(Map<String, dynamic> row) {
  return <double>{
    for (final String id in readIdsOf(row))
      if (chapterNumberFromId(id) != null) chapterNumberFromId(id)!,
  };
}

ReaderProgress? progressFromRow(Map<String, dynamic> row) {
  final double? chapter = (row['last_chapter_number'] as num?)?.toDouble();
  if (chapter == null) return null;
  return ReaderProgress(
    chapter: chapter,
    page: (row['last_page'] as num?)?.toInt() ?? 0,
    pageCount: 0,
    progress: ((row['scroll_fraction'] as num?)?.toDouble() ?? 0).clamp(0, 1).toDouble(),
    updatedAt: parseSyncTime(row['client_updated_at']) ??
        DateTime.now().toUtc(),
  );
}

Map<String, dynamic> bookmarkRowFromBookmark(
  Bookmark bookmark,
  DateTime clientUpdatedAt, {
  DateTime? deletedAt,
}) {
  return <String, dynamic>{
    'id': bookmark.id,
    'source_id': bookmark.sourceId,
    'manga_id': bookmark.mangaId,
    'chapter_id': bookmark.chapterId,
    'page_index': bookmark.pageIndex,
    'note': bookmark.note,
    'created_at': bookmark.createdAt.toUtc().toIso8601String(),
    'client_updated_at': syncTimeText(clientUpdatedAt),
    'deleted_at': deletedAt == null ? null : syncTimeText(deletedAt),
  };
}

Map<String, dynamic> tombstoneBookmarkRow(
  Bookmark bookmark,
  DateTime deletedAt,
) {
  return bookmarkRowFromBookmark(bookmark, deletedAt, deletedAt: deletedAt);
}

Bookmark bookmarkFromRow(Map<String, dynamic> row) {
  return Bookmark(
    id: row['id'] as String? ?? '',
    sourceId: row['source_id'] as String? ?? '',
    mangaId: row['manga_id'] as String? ?? '',
    chapterId: row['chapter_id'] as String? ?? '',
    pageIndex: (row['page_index'] as num?)?.toInt() ?? 0,
    note: row['note'] as String?,
    createdAt: parseSyncTime(row['created_at']) ??
        parseSyncTime(row['client_updated_at']) ??
        DateTime.now().toUtc(),
    clientUpdatedAt: parseSyncTime(row['client_updated_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );
}

Map<String, dynamic> historyRowFromItem(
  ReadingHistoryItem item,
  DateTime clientUpdatedAt,
) {
  return <String, dynamic>{
    'id': item.id,
    'source_id': item.sourceId,
    'manga_id': item.mangaId,
    'chapter_id': item.chapterId,
    'chapter_number': item.chapterNumber,
    'read_at': item.readAt.toUtc().toIso8601String(),
    'client_updated_at': syncTimeText(clientUpdatedAt),
  };
}

ReadingHistoryItem historyItemFromRow(Map<String, dynamic> row) {
  final DateTime stamp =
      parseSyncTime(row['client_updated_at']) ??
          parseSyncTime(row['read_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  return ReadingHistoryItem(
    id: row['id'] as String? ?? '',
    sourceId: row['source_id'] as String? ?? '',
    mangaId: row['manga_id'] as String? ?? '',
    chapterId: row['chapter_id'] as String? ?? '',
    chapterNumber: (row['chapter_number'] as num?)?.toDouble(),
    readAt: parseSyncTime(row['read_at']) ?? stamp,
    clientUpdatedAt: stamp,
  );
}

Map<String, dynamic> statsRowFromDay(
  String day,
  DailyReadingStats stats,
  DateTime clientUpdatedAt,
) {
  return <String, dynamic>{
    'day': day,
    'seconds_read': stats.secondsRead,
    'chapters_read': stats.chaptersRead,
    'client_updated_at': syncTimeText(clientUpdatedAt),
  };
}

String statsDayFromRow(Map<String, dynamic> row) {
  final Object? raw = row['day'];
  if (raw is String) return raw.length > 10 ? raw.substring(0, 10) : raw;
  return raw?.toString() ?? '';
}

DailyReadingStats statsFromRow(Map<String, dynamic> row) {
  return DailyReadingStats(
    secondsRead: intOf(row['seconds_read']),
    chaptersRead: intOf(row['chapters_read']),
    clientUpdatedAt: parseSyncTime(row['client_updated_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );
}

Map<String, dynamic> settingsRowFromPayload(
  Map<String, dynamic> payload,
  DateTime clientUpdatedAt,
) {
  return <String, dynamic>{
    'settings': payload,
    'client_updated_at': syncTimeText(clientUpdatedAt),
  };
}

Map<String, dynamic> settingsPayloadFromRow(Map<String, dynamic> row) {
  final Object? raw = row['settings'];
  if (raw is Map) return raw.cast<String, dynamic>();
  return <String, dynamic>{};
}
