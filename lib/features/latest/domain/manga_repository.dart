import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import 'manga_meta.dart';

/// Data source for the manga catalogue.
///
/// Replace the mock implementation with a real API client later without
/// touching the presentation layer.
abstract interface class MangaRepository {
  /// One page of the latest chapter list. Page one is the first page.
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
