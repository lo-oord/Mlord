import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import 'manga_meta.dart';

/// Data source for the manga catalogue.
///
/// Replace the mock implementation with a real API client later without
/// touching the presentation layer.
abstract interface class MangaRepository {
  /// Latest chapter list, ordered by the source from newest update to oldest.
  ///
  /// This is the source contract (getLatest): page 1 is the newest update and
  /// later pages continue the same list. The app appends page n+1 after page n
  /// and never sorts. A source that cannot order by update must say so in its
  /// own documentation.
  Future<List<Manga>> getLatest({int page = 1});

  /// The facts of one work that the list cards need, fetched on demand.
  Future<MangaMeta?> fetchMeta(String mangaId);

  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  });

  Future<List<Manga>> fetchSuggestions({int limit});

  Future<Manga?> fetchRandom();

  Future<MangaFacets> fetchFacets();
}
