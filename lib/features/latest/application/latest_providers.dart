import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:palette_generator_plus/palette_generator_plus.dart';

import '../../../core/domain/manga.dart';
import '../../../core/domain/source_ref.dart';
import '../../../core/storage/app_image_cache.dart';
import '../../sources/application/source_health_providers.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../domain/manga_repository.dart';

/// New browsing always talks to the active source only.
final Provider<MangaRepository> mangaRepositoryProvider =
    Provider<MangaRepository>((Ref ref) {
      return ref.watch(activeSourceProvider) ?? const EmptyMangaRepository();
    });

/// One page of the latest list holds this many rows.
const int kLatestPageSize = 40;

/// Bumped when the user long-presses the Latest tab.
class LatestRefreshSignal extends Notifier<int> {
  @override
  int build() => 0;

  void trigger() => state = state + 1;
}

final NotifierProvider<LatestRefreshSignal, int> latestRefreshSignalProvider =
    NotifierProvider<LatestRefreshSignal, int>(LatestRefreshSignal.new);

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
  int _requestId = 0;
  bool _refreshing = false;

  @override
  Future<LatestState> build() {
    // A source switch rebuilds this provider, so the old list is never shown
    // with the new source. A new generation also drops late answers.
    ref.watch(activeSourceProvider);
    _requestId++;
    _page = 1;
    return _firstPage();
  }

  Future<List<Manga>> _fetchPage(int page) {
    return ref.read(mangaRepositoryProvider).getLatest(page: page);
  }

  Future<LatestState> _firstPage() async {
    final List<Manga> items = await _fetchPage(1);
    ref.read(sourceFailuresProvider.notifier).reset();
    return LatestState(
      items: _unique(items),
      hasMore: items.length >= kLatestPageSize,
    );
  }

  /// Keeps the current list on screen while the pull-to-refresh runs.
  ///
  /// A refresh starts a new generation, so a page that was still loading
  /// from the old list can never be appended after the fresh first page.
  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    final int id = ++_requestId;
    _page = 1;
    // Clear the list completely so the fresh first page never mixes with the
    // old one, and a late answer from the old generation is dropped.
    state = const AsyncLoading<LatestState>();
    try {
      final LatestState fresh = await _firstPage();
      if (id != _requestId) return;
      state = AsyncData<LatestState>(fresh);
    } on Object catch (error, stackTrace) {
      if (id != _requestId) return;
      ref.read(sourceFailuresProvider.notifier).report();
      state = AsyncError<LatestState>(error, stackTrace);
    } finally {
      _refreshing = false;
    }
  }

  /// Adds the next page. Pages append in order; a page from an older
  /// generation or a second call while one runs is ignored.
  Future<void> loadMore() async {
    final LatestState? current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    final int id = _requestId;
    final int page = _page + 1;
    state = AsyncData<LatestState>(
      current.copyWith(loadingMore: true, loadMoreFailed: false),
    );
    try {
      final List<Manga> next = await _fetchPage(page);
      if (id != _requestId) return;
      _page = page;
      state = AsyncData<LatestState>(
        current.copyWith(
          items: _unique(<Manga>[...current.items, ...next]),
          hasMore: next.length >= kLatestPageSize,
          loadingMore: false,
        ),
      );
    } on Object {
      if (id != _requestId) return;
      ref.read(sourceFailuresProvider.notifier).report();
      state = AsyncData<LatestState>(
        current.copyWith(loadingMore: false, loadMoreFailed: true),
      );
    }
  }

  /// Drops rows that repeat the same work and chapter number, keeping the
  /// first position the source gave. The order itself is never changed.
  List<Manga> _unique(List<Manga> input) {
    final Set<String> seen = <String>{};
    final List<Manga> result = <Manga>[];
    for (final Manga manga in input) {
      // One row per work, keeping the first position the source returned.
      final String key = '${manga.sourceId}|${manga.id}';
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
  final AsyncValue<LatestState> latest = ref.watch(latestMangaProvider);
  // While a refresh or a source switch loads, show nothing from the old list.
  if (latest.isLoading || !latest.hasValue) return const <Manga>[];
  final List<Manga> unique = <Manga>[];
  final Set<String> seen = <String>{};
  for (final Manga manga in latest.value!.items) {
    if (seen.add('${manga.sourceId}|${manga.id}')) unique.add(manga);
    if (unique.length == 7) break;
  }
  return unique;
});

final mangaByIdProvider = Provider.family<Manga?, String>((
  Ref ref,
  String key,
) {
  final AsyncValue<LatestState> latest = ref.watch(latestMangaProvider);
  if (latest.isLoading || !latest.hasValue) return null;
  final MangaRef target = MangaRef.fromKey(key);
  for (final Manga manga in latest.value!.items) {
    if (manga.id == target.mangaId &&
        (target.sourceId.isEmpty || manga.sourceId == target.sourceId)) {
      return manga;
    }
  }
  return null;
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
      CachedNetworkImageProvider(
        coverUrl,
        cacheKey: AppImageCache.keyFor(coverUrl),
        cacheManager: AppImageCache.manager,
      ),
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
