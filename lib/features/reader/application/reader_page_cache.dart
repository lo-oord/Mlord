import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/reader_page.dart';

/// Short in-memory cache of chapter page lists.
///
/// The current chapter and the next one are fetched early, so opening either
/// one never waits for the page list again while the reader stays open.
class ReaderPageCache {
  static const int _maxEntries = 12;

  final Map<String, List<ReaderPage>> _entries = <String, List<ReaderPage>>{};

  String _key(String sourceId, String mangaId, double chapter) =>
      '$sourceId|$mangaId|$chapter';

  List<ReaderPage>? read(String sourceId, String mangaId, double chapter) =>
      _entries[_key(sourceId, mangaId, chapter)];

  void write(
    String sourceId,
    String mangaId,
    double chapter,
    List<ReaderPage> pages,
  ) {
    final String key = _key(sourceId, mangaId, chapter);
    _entries.remove(key);
    _entries[key] = pages;
    while (_entries.length > _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  void clear() => _entries.clear();
}

final Provider<ReaderPageCache> readerPageCacheProvider =
    Provider<ReaderPageCache>((Ref ref) => ReaderPageCache());
