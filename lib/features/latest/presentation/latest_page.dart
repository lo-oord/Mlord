import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../sources/application/source_health_providers.dart';
import '../../library/presentation/library_actions.dart';
import '../../latest/application/latest_providers.dart';
import '../../../core/domain/manga.dart';
import 'widgets/hero_backdrop.dart';
import 'widgets/hero_section.dart';
import 'widgets/latest_chapter_card.dart';
import 'widgets/latest_section_header.dart';
import 'widgets/latest_skeleton.dart';

class LatestPage extends ConsumerStatefulWidget {
  const LatestPage({super.key});

  @override
  ConsumerState<LatestPage> createState() => _LatestPageState();
}

class _LatestPageState extends ConsumerState<LatestPage> {
  final ScrollController _scroll = ScrollController();
  bool _timedOut = false;
  bool _externalRefreshRunning = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Long press on the Latest tab: smooth scroll to top, then refresh.
  Future<void> _handleExternalRefresh() async {
    if (_externalRefreshRunning) return;
    _externalRefreshRunning = true;
    try {
      if (_scroll.hasClients) {
        await _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
      if (!mounted) return;
      await ref.read(latestMangaProvider.notifier).refresh();
    } finally {
      _externalRefreshRunning = false;
    }
  }

  void _onTimeout() {
    if (!mounted || _timedOut) return;
    setState(() => _timedOut = true);
  }

  void _retry() {
    setState(() => _timedOut = false);
    ref.invalidate(latestMangaProvider);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LatestState> latest = ref.watch(latestMangaProvider);
    final List<Manga> featured = ref.watch(featuredMangaProvider);
    final int heroIndex = ref.watch(heroIndexProvider);
    final Manga? heroManga = featured.isEmpty
        ? null
        : featured[heroIndex.clamp(0, featured.length - 1)];
    final Color? heroColor = heroManga == null
        ? null
        : ref.watch(coverPaletteProvider(heroManga.coverUrl)).value;

    ref.listen(latestMangaProvider, (_, AsyncValue<LatestState> next) {
      if (next.hasValue && _timedOut) setState(() => _timedOut = false);
    });

    ref.listen<int>(latestRefreshSignalProvider, (int? previous, int next) {
      _handleExternalRefresh();
    });

    ref.listen<int>(sourceFailuresProvider, (int? previous, int next) {
      if (next < 3 || ref.read(sourceHintShownProvider)) return;
      ref.read(sourceHintShownProvider.notifier).showOnce();
      AppToast.warning(context, context.l10n.sourcesFailuresHint);
    });

    return Scaffold(
      body: Stack(
        children: <Widget>[
          if (heroManga != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: math.min(
                AppSizes.heroBackdropHeight,
                MediaQuery.sizeOf(context).height * 0.72,
              ),
              child: HeroBackdrop(color: heroColor),
            ),
          RefreshIndicator(
            onRefresh: () => ref.read(latestMangaProvider.notifier).refresh(),
            edgeOffset: MediaQuery.paddingOf(context).top,
            color: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: SkeletonFade(child: _buildBody(context, latest)),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, AsyncValue<LatestState> latest) {
    if (_timedOut) {
      return KeyedSubtree(
        key: const ValueKey<String>('latest-error'),
        child: _ScrollableState(child: _errorView(context)),
      );
    }

    return latest.when(
      skipLoadingOnRefresh: false,
      loading: () => LoadingTimeout(
        key: const ValueKey<String>('latest-loading'),
        onTimeout: _onTimeout,
        child: const LatestSkeleton(),
      ),
      error: (Object error, StackTrace stack) => KeyedSubtree(
        key: const ValueKey<String>('latest-error'),
        child: _ScrollableState(child: _errorView(context)),
      ),
      data: (LatestState data) {
        final List<Manga> items = data.items;
        if (items.isEmpty) {
          return KeyedSubtree(
            key: const ValueKey<String>('latest-empty'),
            child: _ScrollableState(
              child: AppStateView(
                icon: PhosphorIconsRegular.books,
                title: context.l10n.latestEmptyTitle,
                description: context.l10n.latestEmptyDescription,
              ),
            ),
          );
        }
        return KeyedSubtree(
          key: const ValueKey<String>('latest-data'),
          child: _LatestContent(state: data, controller: _scroll),
        );
      },
    );
  }

  Widget _errorView(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppStateView(
          icon: PhosphorIconsRegular.warningCircle,
          title: context.l10n.latestErrorTitle,
          description: context.l10n.latestErrorDescription,
          onRetry: _retry,
        ),
        const SizedBox(height: AppSizes.sm),
        TextButton.icon(
          onPressed: () => context.push(AppRoutes.settings),
          icon: const Icon(PhosphorIconsRegular.arrowsLeftRight, size: 16),
          label: Text(context.l10n.latestSwitchSource),
        ),
      ],
    );
  }
}

class _LatestContent extends ConsumerWidget {
  const _LatestContent({required this.state, required this.controller});

  final LatestState state;
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final double topInset = MediaQuery.paddingOf(context).top;
    final List<Manga> items = state.items;

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification.metrics.extentAfter < 480) {
          ref.read(latestMangaProvider.notifier).loadMore();
        }
        return false;
      },
      child: CustomScrollView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: topInset + AppSizes.sm),
              child: HeroSection(items: items.take(7).toList(growable: false)),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSizes.xxxl)),
          const SliverToBoxAdapter(child: LatestSectionHeader()),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.pageHorizontalPadding,
              vertical: AppSizes.sm,
            ),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: AppSizes.sm),
              itemBuilder: (BuildContext context, int index) {
                final Manga manga = items[index];
                return RepaintBoundary(
                  key: ValueKey<String>('${manga.id}#${manga.latestChapter}'),
                  child:
                      LatestChapterCard(
                            manga: manga,
                            onTap: () =>
                                context.push(AppRoutes.mangaDetail(manga.id)),
                            onLongPress: (Rect anchor) =>
                                showLatestMangaActions(
                                  context: context,
                                  ref: ref,
                                  manga: manga,
                                  anchor: anchor,
                                ),
                          )
                          .animate(delay: (index.clamp(0, 8) * 55).ms)
                          .fadeIn(duration: 320.ms, curve: Curves.easeOut)
                          .slideY(
                            begin: 0.08,
                            end: 0,
                            duration: 320.ms,
                            curve: Curves.easeOutCubic,
                          ),
                );
              },
            ),
          ),
          SliverToBoxAdapter(child: _LatestFooter(state: state)),
          const SliverToBoxAdapter(
            child: SizedBox(height: AppSizes.pageBottomInset + AppSizes.lg),
          ),
        ],
      ),
    );
  }
}

/// Loading, retry and end marker of the endless latest list.
class _LatestFooter extends ConsumerWidget {
  const _LatestFooter({required this.state});

  final LatestState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    if (state.loadMoreFailed) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pageHorizontalPadding,
          vertical: AppSizes.md,
        ),
        child: Material(
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            onTap: () => ref.read(latestMangaProvider.notifier).loadMore(),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    PhosphorIconsRegular.arrowsClockwise,
                    size: 17,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Text(
                    l10n.latestLoadMoreError,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 12.5,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (state.loadingMore) {
      return Padding(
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
      );
    }
    if (!state.hasMore && state.items.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.lg),
        child: Center(
          child: Text(
            l10n.latestEndReached,
            style: AppTextStyles.label.copyWith(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return const SizedBox(height: AppSizes.lg);
  }
}

class _ScrollableState extends StatelessWidget {
  const _ScrollableState({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: ClampingScrollPhysics(),
      ),
      slivers: <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.pageHorizontalPadding,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(
                  bottom: AppSizes.pageBottomInset,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
