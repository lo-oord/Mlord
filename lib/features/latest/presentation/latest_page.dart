import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/l10n/l10n.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/snackbars.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../library/presentation/library_actions.dart';
import '../application/latest_providers.dart';
import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_status.dart';
import 'widgets/hero_backdrop.dart';
import 'widgets/hero_section.dart';
import 'widgets/latest_chapter_card.dart';
import 'widgets/latest_section_header.dart';
import 'widgets/latest_skeleton.dart';

class LatestPage extends ConsumerWidget {
  const LatestPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Manga>> latest =
        ref.watch(latestMangaProvider, skipLoadingOnRefresh: true);
    final List<Manga> featured = ref.watch(featuredMangaProvider);
    final int heroIndex = ref.watch(heroIndexProvider);
    final Manga? heroManga = featured.isEmpty
        ? null
        : featured[heroIndex.clamp(0, featured.length - 1)];
    final Color? heroColor = heroManga == null
        ? null
        : ref.watch(coverPaletteProvider(heroManga.coverUrl)).value;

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
            child: Skeletonizer(
              enabled: latest.isLoading,
              enableSwitchAnimation: true,
              child: latest.when(
                loading: () => _LatestContent(items: _latestSkeletonItems),
                error: (Object error, StackTrace stack) => _ScrollableState(
                  child: AppStateView(
                    icon: PhosphorIconsRegular.warningCircle,
                    title: context.l10n.latestErrorTitle,
                    description: context.l10n.latestErrorDescription,
                    onRetry: () => ref.invalidate(latestMangaProvider),
                  ),
                ),
                data: (List<Manga> items) {
                  if (items.isEmpty) {
                    return _ScrollableState(
                      child: AppStateView(
                        icon: PhosphorIconsRegular.books,
                        title: context.l10n.latestEmptyTitle,
                        description: context.l10n.latestEmptyDescription,
                      ),
                    );
                  }
                  return _LatestContent(items: items);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestContent extends ConsumerWidget {
  const _LatestContent({required this.items});

  final List<Manga> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final double topInset = MediaQuery.paddingOf(context).top;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: topInset + AppSizes.sm),
            child: HeroSection(items: items.take(7).toList(growable: false)),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSizes.xxxl)),
        SliverToBoxAdapter(
          child: LatestSectionHeader(
            onViewAll: () => showComingSoonSnackBar(context),
          ),
        ),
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
                child: LatestChapterCard(
                  manga: manga,
                  onTap: () => context.push(AppRoutes.mangaDetail(manga.id)),
                  onLongPress: (Rect anchor) => showLatestMangaActions(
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
        const SliverToBoxAdapter(
          child: SizedBox(height: AppSizes.pageBottomInset + AppSizes.lg),
        ),
      ],
    );
  }
}

class _ScrollableState extends StatelessWidget {
  const _ScrollableState({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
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
                padding: const EdgeInsets.only(bottom: AppSizes.pageBottomInset),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

final List<Manga> _latestSkeletonItems = List<Manga>.generate(
  6,
  (int index) => Manga(
    id: 'latest-skeleton-$index',
    title: 'Loading manga title',
    coverUrl: '',
    genres: const <String>['Action', 'Drama'],
    latestChapter: 12,
    updatedAt: DateTime(2024),
    isNew: false,
    description: 'Loading description',
    releaseYear: 2024,
    rating: 4.5,
    status: MangaStatus.ongoing,
  ),
);
