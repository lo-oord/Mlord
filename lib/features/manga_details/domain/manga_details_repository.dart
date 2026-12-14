import 'manga_details.dart';

/// Data source for a single manga and its chapters.
///
/// Swap the mock implementation with a real API client later without
/// changing the presentation layer.
abstract interface class MangaDetailsRepository {
  Future<MangaDetails> fetchDetails(String mangaId);
}
