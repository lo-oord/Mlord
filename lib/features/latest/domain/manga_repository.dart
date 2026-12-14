import 'manga.dart';

/// Data source for the latest manga feed.
///
/// Replace the mock implementation with a real API client later without
/// touching the presentation layer.
abstract interface class MangaRepository {
  Future<List<Manga>> fetchLatestManga();
}
