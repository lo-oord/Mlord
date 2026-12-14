import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../application/latest_providers.dart';
import '../domain/manga.dart';
import 'widgets/hero_backdrop.dart';
import 'widgets/hero_section.dart';
import 'widgets/latest_chapter_card.dart';
import 'widgets/latest_section_header.dart';
import 'widgets/latest_skeleton.dart';

class LatestPage extends ConsumerWidget {
  const LatestPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Manga>> latest = ref.watch(latestMangaProvider);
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
            child: latest.when(
              loading: () => const LatestSkeleton(),
              error: (Object error, StackTrace stack) => _ScrollableState(
                child: AppStateView(
                  icon: PhosphorIconsRegular.warningCircle,
                  title: AppStrings.latestErrorTitle,
                  description: AppStrings.latestErrorDescription,
                  onRetry: () => ref.invalidate(latestMangaProvider),
                ),
              ),
              data: (List<Manga> items) {
                if (items.isEmpty) {
                  return const _ScrollableState(
                    child: AppStateView(
                      icon: PhosphorIconsRegular.books,
                      title: AppStrings.latestEmptyTitle,
                      description: AppStrings.latestEmptyDescription,
                    ),
                  );
                }
                return _LatestContent(items: items);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestContent extends StatelessWidget {
  const _LatestContent({required this.items});

  final List<Manga> items;

  @override
  Widget build(BuildContext context) {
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
            onViewAll: () => _showComingSoon(context),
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

  void _showComingSoon(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.comingSoon,
            style: AppTextStyles.label.copyWith(color: scheme.onSurface),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: scheme.surfaceContainerHigh,
          elevation: 0,
          shape: const StadiumBorder(),
          margin: const EdgeInsets.fromLTRB(
            AppSizes.xxl,
            AppSizes.sm,
            AppSizes.xxl,
            AppSizes.pageBottomInset,
          ),
        ),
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
