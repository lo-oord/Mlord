import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../latest/application/latest_providers.dart';
import '../../sources/application/sources_providers.dart';
import '../../latest/domain/manga_repository.dart';

class ExploreState {
  const ExploreState({
    required this.items,
    required this.hasMore,
    required this.filters,
    required this.query,
    this.loadingMore = false,
  });

  final List<Manga> items;
  final bool hasMore;
  final MangaFilter filters;
  final String query;
  final bool loadingMore;

  bool get isDefault => query.trim().isEmpty && !filters.isActive;

  ExploreState copyWith({
    List<Manga>? items,
    bool? hasMore,
    MangaFilter? filters,
    String? query,
    bool? loadingMore,
  }) {
    return ExploreState(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      filters: filters ?? this.filters,
      query: query ?? this.query,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

class ExploreController extends AsyncNotifier<ExploreState> {
  String _query = '';
  MangaFilter _filter = const MangaFilter();

  @override
  Future<ExploreState> build() {
    // Switching the source resets the page, the search and the filters.
    ref.watch(activeSourceIdProvider);
    _query = '';
    _filter = const MangaFilter();
    return _loadFirstPage();
  }

  Future<ExploreState> _loadFirstPage() async {
    final MangaRepository repository = ref.read(mangaRepositoryProvider);
    if (_query.trim().isEmpty && !_filter.isActive) {
      final List<Manga> suggestions = await repository.fetchSuggestions(
        limit: AppSizes.explorePageSize,
      );
      return ExploreState(
        items: suggestions,
        hasMore: false,
        filters: _filter,
        query: _query,
      );
    }

    final List<Manga> results = await repository.search(
      query: _query,
      filter: _filter,
      offset: 0,
      limit: AppSizes.explorePageSize,
    );
    return ExploreState(
      items: results,
      hasMore: results.length == AppSizes.explorePageSize,
      filters: _filter,
      query: _query,
    );
  }

  Future<void> _reload() async {
    // Keep the current list on screen while the new one loads, so a search or
    // a pull-to-refresh never drops the page back to a skeleton.
    if (!state.hasValue) state = const AsyncLoading<ExploreState>();
    try {
      state = AsyncData<ExploreState>(await _loadFirstPage());
    } on Object catch (error, stackTrace) {
      state = AsyncError<ExploreState>(error, stackTrace);
    }
  }

  Future<void> setQuery(String query) async {
    if (query == _query) return;
    _query = query;
    await _reload();
  }

  Future<void> setFilter(MangaFilter filter) async {
    _filter = filter;
    await _reload();
  }

  Future<void> refresh() => _reload();

  Future<void> loadMore() async {
    final ExploreState? current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;

    state = AsyncData<ExploreState>(current.copyWith(loadingMore: true));
    try {
      final MangaRepository repository = ref.read(mangaRepositoryProvider);
      final List<Manga> next = await repository.search(
        query: _query,
        filter: _filter,
        offset: current.items.length,
        limit: AppSizes.explorePageSize,
      );
      state = AsyncData<ExploreState>(
        current.copyWith(
          items: <Manga>[...current.items, ...next],
          hasMore: next.length == AppSizes.explorePageSize,
          loadingMore: false,
        ),
      );
    } on Object {
      state = AsyncData<ExploreState>(current.copyWith(loadingMore: false));
    }
  }
}

final exploreFacetsProvider = FutureProvider<MangaFacets>((Ref ref) {
  return ref.watch(mangaRepositoryProvider).fetchFacets();
});

final AsyncNotifierProvider<ExploreController, ExploreState> exploreProvider =
    AsyncNotifierProvider<ExploreController, ExploreState>(
      ExploreController.new,
    );
