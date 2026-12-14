import '../domain/manga.dart';
import '../domain/manga_repository.dart';
import 'mock_manga_data.dart';

/// In-memory repository with a short delay so loading states are visible.
class MockMangaRepository implements MangaRepository {
  const MockMangaRepository();

  @override
  Future<List<Manga>> fetchLatestManga() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return MockMangaData.items;
  }
}
