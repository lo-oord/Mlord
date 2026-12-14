import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:palette_generator_plus/palette_generator_plus.dart';

import '../../../core/domain/manga.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../domain/manga_repository.dart';

/// Follows the enabled sources: Team X when it is on, empty otherwise.
final Provider<MangaRepository> mangaRepositoryProvider =
    Provider<MangaRepository>((Ref ref) {
      if (ref.watch(activeSourceProvider) == null) {
        return const EmptyMangaRepository();
      }
      return ref.watch(teamXRepositoryProvider);
    });

/// One page of the latest list holds this many rows.
const int kLatestPageSize = 40;

class LatestState {
  const LatestState({
    this.items = const <Manga>[],
    this.hasMore = true,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<Manga> items;
  final bool hasMore;
  final bool loadingMore;
  final bool loadMoreFailed;

  LatestState copyWith({
    List<Manga>? items,
    bool? hasMore,
    bool? loadingMore,
    bool? loadMoreFailed,
  }) {
    return LatestState(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }
}

class LatestMangaNotifier extends AsyncNotifier<LatestState> {
  int _page = 1;
  bool _fetching = false;

  @override
  Future<LatestState> build() {
    _page = 1;
    return _firstPage();
  }

  Future<LatestState> _firstPage() async {
    final List<Manga> items = await ref
        .watch(mangaRepositoryProvider)
        .fetchLatestManga();
    return LatestState(
      items: _unique(items),
      hasMore: items.length >= kLatestPageSize,
    );
  }

  /// Keeps the current list on screen while the pull-to-refresh runs.
  Future<void> refresh() async {
    if (_fetching) return;
    _fetching = true;
    try {
      _page = 1;
      state = AsyncData<LatestState>(await _firstPage());
    } on Object catch (error, stackTrace) {
      state = AsyncError<LatestState>(error, stackTrace);
    } finally {
      _fetching = false;
    }
  }

  /// Adds the next page. A second call while one runs is ignored.
  Future<void> loadMore() async {
    final LatestState? current = state.value;
    if (current == null ||
        !current.hasMore ||
        current.loadingMore ||
        _fetching) {
      return;
    }
    _fetching = true;
    state = AsyncData<LatestState>(
      current.copyWith(loadingMore: true, loadMoreFailed: false),
    );
    try {
      final List<Manga> next = await ref
          .read(mangaRepositoryProvider)
          .fetchLatestManga(page: _page + 1);
      _page++;
      state = AsyncData<LatestState>(
        current.copyWith(
          items: _unique(<Manga>[...current.items, ...next]),
          hasMore: next.length >= kLatestPageSize,
          loadingMore: false,
        ),
      );
    } on Object {
      state = AsyncData<LatestState>(
        current.copyWith(loadingMore: false, loadMoreFailed: true),
      );
    } finally {
      _fetching = false;
    }
  }

  /// Drops rows that repeat the same work and chapter number.
  List<Manga> _unique(List<Manga> input) {
    final Set<String> seen = <String>{};
    final List<Manga> result = <Manga>[];
    for (final Manga manga in input) {
      final String key = '${manga.id}#${manga.latestChapter}';
      if (seen.add(key)) result.add(manga);
    }
    return result;
  }
}

final AsyncNotifierProvider<LatestMangaNotifier, LatestState>
latestMangaProvider = AsyncNotifierProvider<LatestMangaNotifier, LatestState>(
  LatestMangaNotifier.new,
);

/// Up to seven covers shown in the hero carousel.
final Provider<List<Manga>> featuredMangaProvider = Provider<List<Manga>>((
  Ref ref,
) {
  final List<Manga>? items = ref.watch(latestMangaProvider).value?.items;
  if (items == null) return const <Manga>[];
  final List<Manga> unique = <Manga>[];
  final Set<String> seen = <String>{};
  for (final Manga manga in items) {
    if (seen.add(manga.id)) unique.add(manga);
    if (unique.length == 7) break;
  }
  return unique;
});

Manga? _findById(List<Manga> items, String id) {
  for (final Manga manga in items) {
    if (manga.id == id) return manga;
  }
  return null;
}

final mangaByIdProvider = Provider.family<Manga?, String>((Ref ref, String id) {
  return _findById(
    ref.watch(latestMangaProvider).value?.items ?? const <Manga>[],
    id,
  );
});

class HeroIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final NotifierProvider<HeroIndexNotifier, int> heroIndexProvider =
    NotifierProvider<HeroIndexNotifier, int>(HeroIndexNotifier.new);

/// Dominant cover color used for the soft backdrop gradient.
final coverPaletteProvider = FutureProvider.family<Color?, String>((
  Ref ref,
  String coverUrl,
) async {
  try {
    final PaletteGenerator palette = await PaletteGenerator.fromImageProvider(
      CachedNetworkImageProvider(coverUrl),
      size: const Size(96, 144),
      maximumColorCount: 8,
    );
    final PaletteColor? color =
        palette.darkVibrantColor ??
        palette.vibrantColor ??
        palette.darkMutedColor ??
        palette.dominantColor;
    return color?.color;
  } on Object {
    return null;
  }
});
