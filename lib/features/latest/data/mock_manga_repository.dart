import 'dart:math';

import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../domain/manga_repository.dart';
import 'mock_manga_data.dart';

/// In-memory repository with short delays so loading states are visible.
class MockMangaRepository implements MangaRepository {
  const MockMangaRepository();

  static const Duration _delay = Duration(milliseconds: 700);

  @override
  Future<List<Manga>> fetchLatestManga() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final List<Manga> items = MockMangaData.items;
    items.sort((Manga a, Manga b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final String term = query.trim().toLowerCase();

    final List<Manga> matches = MockMangaData.items.where((Manga manga) {
      if (term.isNotEmpty) {
        final bool hit = manga.title.toLowerCase().contains(term) ||
            manga.description.toLowerCase().contains(term) ||
            manga.genres.any((String g) => g.toLowerCase().contains(term));
        if (!hit) return false;
      }
      if (filter.genres.isNotEmpty &&
          !filter.genres.every(manga.genres.contains)) {
        return false;
      }
      if (filter.status != null && manga.status != filter.status) return false;
      if (filter.year != null && manga.releaseYear != filter.year) return false;
      return true;
    }).toList();

    _sort(matches, filter.sort);

    if (offset >= matches.length) return const <Manga>[];
    final int end = min(offset + limit, matches.length);
    return matches.sublist(offset, end);
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    await Future<void>.delayed(_delay);
    final List<Manga> items = MockMangaData.items
      ..sort((Manga a, Manga b) => b.rating.compareTo(a.rating));
    return items.take(limit).toList(growable: false);
  }

  @override
  Future<Manga?> fetchRandom() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final List<Manga> items = MockMangaData.items;
    return items[Random().nextInt(items.length)];
  }

  @override
  Future<MangaFacets> fetchFacets() async {
    final List<Manga> items = MockMangaData.items;
    final Set<String> genres = <String>{
      for (final Manga manga in items) ...manga.genres,
    };
    final Set<int> years = <int>{
      for (final Manga manga in items) manga.releaseYear,
    };
    return MangaFacets(
      genres: genres.toList()..sort(),
      years: years.toList()..sort((int a, int b) => b.compareTo(a)),
    );
  }

  void _sort(List<Manga> items, MangaSort sort) {
    switch (sort) {
      case MangaSort.rating:
        items.sort((Manga a, Manga b) => b.rating.compareTo(a.rating));
      case MangaSort.newest:
        items.sort((Manga a, Manga b) => b.updatedAt.compareTo(a.updatedAt));
      case MangaSort.title:
        items.sort((Manga a, Manga b) => a.title.compareTo(b.title));
    }
  }
}
