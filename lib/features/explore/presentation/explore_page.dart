import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_state_view.dart';
import 'widgets/manga_result_tile.dart';
import '../../latest/application/latest_providers.dart';
import '../application/explore_providers.dart';
import 'widgets/explore_filter_sheet.dart';
import 'widgets/explore_search_bar.dart';
import 'widgets/explore_skeleton.dart';

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key});

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool _timedOut = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(exploreProvider.notifier).setQuery(value);
    });
  }

  void _onTimeout() {
    if (!mounted || _timedOut) return;
    setState(() => _timedOut = true);
  }

  void _retry() {
    setState(() => _timedOut = false);
    ref.invalidate(exploreProvider);
  }

  Future<void> _openFilters() async {
    final ExploreState? state = ref.read(exploreProvider).value;
    final MangaFilter filter = state?.filters ?? const MangaFilter();
    final MangaFilter? result = await showExploreFilterSheet(
      context: context,
      current: filter,
    );
    if (result != null) {
      await ref.read(exploreProvider.notifier).setFilter(result);
    }
  }

  Future<void> _openRandom() async {
    final Manga? manga = await ref.read(mangaRepositoryProvider).fetchRandom();
    if (!mounted || manga == null) return;
    context.push(
      AppRoutes.mangaDetail(manga.id, source: manga.sourceId),
    );
  }

  void _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < 320) {
      ref.read(exploreProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AsyncValue<ExploreState> asyncState = ref.watch(exploreProvider);
    final ExploreState? state = asyncState.value;
    final bool filtersActive = state?.filters.isActive ?? false;
    final bool firstLoad = asyncState.isLoading && !asyncState.hasValue;

    ref.listen(exploreProvider, (_, AsyncValue<ExploreState> next) {
      if (_timedOut && !next.isLoading) setState(() => _timedOut = false);
    });

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(exploreProvider.notifier).refresh(),
          color: scheme.primary,
          backgroundColor: scheme.surfaceContainerHigh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) {
              _onScroll(notification);
              return false;
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSizes.pageHorizontalPadding,
                      AppSizes.lg,
                      AppSizes.sm,
                      0,
                    ),
                    child: Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            context.l10n.tabExplore,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.display.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: _openRandom,
                          tooltip: context.l10n.exploreRandom,
                          icon: Icon(
                            PhosphorIconsRegular.shuffle,
                            size: 22,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.pageHorizontalPadding,
                      vertical: AppSizes.lg,
                    ),
                    child: ExploreSearchBar(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onFilter: _openFilters,
                      filtersActive: filtersActive,
                    ),
                  ),
                ),
                if (_timedOut)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSizes.pageBottomInset,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            AppStateView(
                              icon: PhosphorIconsRegular.warningCircle,
                              title: context.l10n.exploreErrorTitle,
                              description: context.l10n.latestErrorDescription,
                              onRetry: _retry,
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  context.push(AppRoutes.settings),
                              icon: const Icon(
                                PhosphorIconsRegular.arrowsLeftRight,
                                size: 16,
                              ),
                              label: Text(
                                context.l10n.exploreSwitchSource,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (firstLoad)
                  SliverToBoxAdapter(
                    child: LoadingTimeout(
                      onTimeout: _onTimeout,
                      child: const ExploreSkeleton(),
                    ),
                  )
                else if (asyncState.hasError && !asyncState.hasValue)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSizes.pageBottomInset,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            AppStateView(
                              icon: PhosphorIconsRegular.warningCircle,
                              title: context.l10n.exploreErrorTitle,
                              description: context.l10n.latestErrorDescription,
                              onRetry: _retry,
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  context.push(AppRoutes.settings),
                              icon: const Icon(
                                PhosphorIconsRegular.arrowsLeftRight,
                                size: 16,
                              ),
                              label: Text(
                                context.l10n.exploreSwitchSource,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (state != null)
                  ..._buildResults(state),
                const SliverToBoxAdapter(
                  child: SizedBox(
                    height: AppSizes.pageBottomInset + AppSizes.lg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildResults(ExploreState state) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    if (state.items.isEmpty) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.pageBottomInset),
              child: AppStateView(
                icon: PhosphorIconsRegular.magnifyingGlass,
                title: context.l10n.exploreNoResultsTitle,
                description: context.l10n.exploreNoResultsDescription,
              ),
            ),
          ),
        ),
      ];
    }

    return <Widget>[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSizes.pageHorizontalPadding,
            AppSizes.sm,
            AppSizes.pageHorizontalPadding,
            AppSizes.xs,
          ),
          child: Text(
            state.isDefault
                ? context.l10n.exploreSuggestions
                : context.l10n.exploreResults,
            style: AppTextStyles.label.copyWith(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pageHorizontalPadding,
        ),
        sliver: SliverList.separated(
          itemCount: state.items.length,
          separatorBuilder: (BuildContext context, int index) => Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.22),
          ),
          itemBuilder: (BuildContext context, int index) {
            final Manga manga = state.items[index];
            return MangaResultTile(
              key: ValueKey<String>(manga.id),
              manga: manga,
              onTap: () => context.push(
                AppRoutes.mangaDetail(manga.id, source: manga.sourceId),
              ),
            );
          },
        ),
      ),
      if (state.loadingMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSizes.lg),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        ),
    ];
  }
}
