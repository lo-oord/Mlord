import '../../latest/data/mock_manga_repository.dart';
import '../../latest/domain/manga.dart';
import '../../latest/domain/manga_repository.dart';
import '../domain/manga_chapter.dart';
import '../domain/manga_details.dart';
import '../domain/manga_details_repository.dart';
import 'manga_details_extra.dart';

/// Builds details and chapters from the same mock catalogue as the feed.
class MockMangaDetailsRepository implements MangaDetailsRepository {
  const MockMangaDetailsRepository({this.catalogue = const MockMangaRepository()});

  final MangaRepository catalogue;

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final List<Manga> items = await catalogue.fetchLatestManga();
    final Manga base = items.firstWhere(
      (Manga manga) => manga.id == mangaId,
      orElse: () => items.first,
    );
    final MangaDetailsExtra extra =
        MangaDetailsExtra.byId[base.id] ?? MangaDetailsExtra.fallback(base.id);

    return MangaDetails(
      id: base.id,
      title: base.title,
      alternativeTitle: extra.alternativeTitle,
      coverUrl: base.coverUrl,
      backgroundUrl: _backgroundUrl(base.id),
      rating: extra.rating,
      releaseYear: extra.releaseYear,
      status: extra.status,
      genres: base.genres,
      description: base.description,
      author: extra.author,
      artist: extra.artist,
      publisher: extra.publisher,
      chapters: _chapters(base),
    );
  }

  String _backgroundUrl(String id) =>
      'https://picsum.photos/seed/mlord-bg-$id/900/1200';

  /// Between 20 and 40 chapters ending at the latest chapter of the feed.
  List<MangaChapter> _chapters(Manga manga) {
    final int seed = manga.id.codeUnits.fold<int>(0, (int a, int b) => a + b);
    final int count = 20 + seed % 21;
    final int lastChapter = manga.latestChapter < count
        ? count
        : manga.latestChapter;

    return List<MangaChapter>.generate(count, (int index) {
      final int number = lastChapter - index;
      final DateTime publishedAt = manga.updatedAt.subtract(
        Duration(days: index * 4 + seed % 3),
      );
      return MangaChapter(
        number: number,
        title: index % 5 == 0 ? 'بداية جديدة' : null,
        thumbnailUrl: manga.coverUrl,
        publishedAt: publishedAt,
      );
    });
  }
}
