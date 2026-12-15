import 'dart:io';

import '../../reader/domain/reader_page.dart';
import '../../../core/domain/source_ref.dart';
import '../../reader/domain/reader_repository.dart';
import 'download_store.dart';

/// Reads finished pages from disk first and the network second.
class OfflineReaderRepository implements ReaderRepository {
  OfflineReaderRepository({
    required this.store,
    required this.source,
    this.sourceId = '',
  });

  final DownloadStore store;
  final ReaderRepository source;
  final String sourceId;


  @override
  Future<List<double>> getChapters(String mangaId) async {
    final List<double> local = (await store.downloadedChapters(
      mangaKey(sourceId, mangaId),
    )).toList();
    try {
      final List<double> remote = await source.getChapters(mangaId);
      final Set<double> merged = <double>{...remote, ...local};
      final List<double> numbers = merged.toList()..sort();
      return numbers;
    } on Object {
      if (local.isEmpty) rethrow;
      return local..sort();
    }
  }

  @override
  Future<List<ReaderPage>> getPages(String mangaId, double chapter) async {
    final String key = mangaKey(sourceId, mangaId);
    final Set<double> finished = await store.downloadedChapters(key);
    if (finished.contains(chapter)) {
      final List<DownloadPageRow> rows = await store.pagesOfChapter(
        key,
        chapter,
      );
      if (rows.isNotEmpty) {
        bool complete = true;
        for (final DownloadPageRow row in rows) {
          if (!await File(row.path).exists()) {
            complete = false;
            break;
          }
        }
        if (complete) {
          return <ReaderPage>[
            for (final DownloadPageRow row in rows) ReaderPage(url: row.path),
          ];
        }
      }
    }
    try {
      return await source.getPages(mangaId, chapter);
    } on Object {
      throw const ChapterUnavailable();
    }
  }
}
