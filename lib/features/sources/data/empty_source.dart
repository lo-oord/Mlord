import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../latest/domain/manga_meta.dart';
import '../../latest/domain/manga_repository.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../manga_details/domain/manga_details_repository.dart';
import '../../reader/domain/reader_page.dart';
import '../../reader/domain/reader_repository.dart';
import '../domain/source_exception.dart';

/// Catalogue used while every source is turned off.
class EmptyMangaRepository implements MangaRepository {
  const EmptyMangaRepository();

  @override
  Future<List<Manga>> fetchLatestManga({int page = 1}) async => const <Manga>[];

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async => null;

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async => const <Manga>[];

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async =>
      const <Manga>[];

  @override
  Future<Manga?> fetchRandom() async => null;

  @override
  Future<MangaFacets> fetchFacets() async =>
      const MangaFacets(genres: <String>[], years: <int>[]);
}

class EmptyDetailsRepository implements MangaDetailsRepository {
  const EmptyDetailsRepository();

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    throw const SourceException('No source is on');
  }
}

class EmptyReaderRepository implements ReaderRepository {
  const EmptyReaderRepository();

  @override
  Future<List<double>> getChapters(String mangaId) async => const <double>[];

  @override
  Future<List<ReaderPage>> getPages(
    String mangaId,
    double chapterNumber,
  ) async {
    throw const SourceException('No source is on');
  }
}
