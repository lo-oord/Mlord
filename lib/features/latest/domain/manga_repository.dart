import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import 'manga_meta.dart';

/// Data source for the manga catalogue.
///
/// Replace the mock implementation with a real API client later without
/// touching the presentation layer.
abstract interface class MangaRepository {
  /// One page of the latest chapter list, in the source's own order.
  ///
  /// The contract: page 1 is the newest update and later pages continue the
  /// same list, so the app can append page n+1 after page n and never sort.
  /// A source that cannot order by update must say so in its own docs.
  Future<List<Manga>> fetchLatestManga({int page = 1});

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
