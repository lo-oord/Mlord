import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';

/// Data source for the manga catalogue.
///
/// Replace the mock implementation with a real API client later without
/// touching the presentation layer.
abstract interface class MangaRepository {
  Future<List<Manga>> fetchLatestManga();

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
