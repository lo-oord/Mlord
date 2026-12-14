import '../../manga_details/data/mock_manga_details_repository.dart';
import '../../manga_details/domain/manga_details_repository.dart';
import '../domain/reader_page.dart';
import '../domain/reader_repository.dart';

/// Webtoon style strips from the public picture service.
///
/// The strips use different widths and heights so the reserved page boxes are
/// exercised, and every chapter has a stable set of pages between launches.
class MockReaderRepository implements ReaderRepository {
  MockReaderRepository({
    this.details = const MockMangaDetailsRepository(),
  });

  final MangaDetailsRepository details;
  final Map<String, List<ReaderPage>> _pages = <String, List<ReaderPage>>{};

  static const Duration _chapterDelay = Duration(milliseconds: 320);

  @override
  Future<List<int>> getChapters(String mangaId) async {
    final chapters = await details.fetchDetails(mangaId);
    return chapters.chapters
        .map((chapter) => chapter.number)
        .toList(growable: false)
      ..sort();
  }

  @override
  Future<List<ReaderPage>> getPages(String mangaId, int chapterNumber) async {
    final String key = '$mangaId:$chapterNumber';
    final List<ReaderPage>? cached = _pages[key];
    if (cached != null) return cached;

    await Future<void>.delayed(_chapterDelay);

    final int seed = _seed('$mangaId-$chapterNumber');
    final int count = 8 + seed % 7;
    final List<ReaderPage> pages = List<ReaderPage>.generate(count, (int index) {
      final int tall = 1200 + (seed + index * 137) % 1400;
      final bool wide = index == 0 && seed % 3 == 0;
      final int width = wide ? 1200 : 800;
      final int height = wide ? 800 : tall;
      return ReaderPage(
        url: 'https://picsum.photos/seed/mlord-$mangaId-$chapterNumber-$index/'
            '$width/$height',
        width: width,
        height: height,
      );
    });

    _pages[key] = pages;
    return pages;
  }

  int _seed(String value) =>
      value.codeUnits.fold<int>(0, (int sum, int unit) => sum + unit);
}
