import 'package:flutter_test/flutter_test.dart';
import 'package:mlord/core/domain/manga.dart';
import 'package:mlord/core/domain/manga_filter.dart';
import 'package:mlord/features/latest/domain/manga_meta.dart';
import 'package:mlord/features/manga_details/domain/manga_chapter.dart';
import 'package:mlord/features/manga_details/domain/manga_details.dart';
import 'package:mlord/features/reader/domain/reader_page.dart';
import 'package:mlord/features/sources/application/source_registry.dart';
import 'package:mlord/features/sources/domain/manga_source.dart';
import 'package:mlord/features/sources/domain/source_info.dart';

/// A source written in one file, like every future source. It never touches
/// the network and proves the registry needs no UI change.
class _FakeSource implements MangaSource {
  @override
  SourceInfo get info => const SourceInfo(
    id: 'fake',
    name: 'Fake',
    logoAsset: 'assets/icons/teamx.png',
    homepage: 'https://example.invalid',
    language: 'ar',
  );

  @override
  SourceCapabilities get capabilities =>
      const SourceCapabilities(search: false, filters: false);

  @override
  Map<String, String> get imageHeaders => const <String, String>{};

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

  @override
  Future<MangaDetails> fetchDetails(String mangaId) =>
      throw UnimplementedError();

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async =>
      const <MangaChapter>[];

  @override
  Future<List<double>> getChapters(String mangaId) async => const <double>[];

  @override
  Future<List<ReaderPage>> getPages(String mangaId, double chapterNumber) =>
      throw UnimplementedError();
}

void main() {
  test('a new source needs one file and one registry line', () {
    SourceRegistry.instance.register(_FakeSource());
    expect(SourceRegistry.instance.byId('fake')?.info.name, 'Fake');
    expect(SourceRegistry.instance.all.length, greaterThanOrEqualTo(1));
  });
}
