import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../latest/domain/manga_meta.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../reader/domain/reader_page.dart';
import '../data/teamx_repository.dart';
import '../domain/manga_source.dart';
import '../domain/source_info.dart';

/// The first source of the app, as one [MangaSource].
///
/// The HTML parser lives in [TeamXRepository]; this file only adapts it, so
/// adding a source means one new file like this one.
class TeamXSource implements MangaSource {
  TeamXSource({TeamXRepository? repository})
    : _repository = repository ?? TeamXRepository();

  final TeamXRepository _repository;

  @override
  SourceInfo get info => AppSources.teamX;

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders => <String, String>{
    'Referer': '${_repository.baseUrl}/',
    ...TeamXRepository.headers,
  };

  Manga _tag(Manga manga) => manga.copyWith(sourceId: info.id);

  @override
  Future<List<Manga>> fetchLatestManga({int page = 1}) async {
    final List<Manga> items = await _repository.fetchLatestManga(page: page);
    return <Manga>[for (final Manga manga in items) _tag(manga)];
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) =>
      _repository.fetchMeta(mangaId);

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    final List<Manga> items = await _repository.search(
      query: query,
      filter: filter,
      offset: offset,
      limit: limit,
    );
    return <Manga>[for (final Manga manga in items) _tag(manga)];
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final List<Manga> items = await _repository.fetchSuggestions(limit: limit);
    return <Manga>[for (final Manga manga in items) _tag(manga)];
  }

  @override
  Future<Manga?> fetchRandom() async {
    final Manga? manga = await _repository.fetchRandom();
    return manga == null ? null : _tag(manga);
  }

  @override
  Future<MangaFacets> fetchFacets() => _repository.fetchFacets();

  @override
  Future<MangaDetails> fetchDetails(String mangaId) =>
      _repository.fetchDetails(mangaId);

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    final MangaDetails details = await _repository.fetchDetails(mangaId);
    return details.chapters;
  }

  @override
  Future<List<double>> getChapters(String mangaId) =>
      _repository.getChapters(mangaId);

  @override
  Future<List<ReaderPage>> getPages(String mangaId, double chapterNumber) =>
      _repository.getPages(mangaId, chapterNumber);
}
