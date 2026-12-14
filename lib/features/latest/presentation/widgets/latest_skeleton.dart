import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/domain/manga_status.dart';
import '../../../../core/widgets/app_skeleton.dart';
import 'latest_chapter_card.dart';
import 'latest_section_header.dart';

/// Latest tab placeholder that keeps the carousel, the section header and the
/// chapter cards in the same sizes as the loaded screen.
class LatestSkeleton extends StatelessWidget {
  const LatestSkeleton({this.cardCount = 3, super.key});

  final int cardCount;

  static Manga get _manga => Manga(
    id: 'skeleton-latest',
    title: 'Loading manga title',
    coverUrl: '',
    genres: const <String>['Loading genre', 'Another genre'],
    latestChapter: 12,
    updatedAt: DateTime.now(),
    isNew: false,
    description: '',
    releaseYear: 2024,
    rating: 8,
    status: MangaStatus.ongoing,
  );

  static void _ignore() {}

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double width = MediaQuery.sizeOf(context).width;
    final double pageWidth = width * AppSizes.heroViewportFraction;
    final double coverHeight = pageWidth * 3 / 2;
    final double topInset = MediaQuery.paddingOf(context).top;
    final Color bone = scheme.onSurface.withValues(alpha: 0.07);
    final Manga manga = _manga;

    return AppSkeleton(
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverToBoxAdapter(child: SizedBox(height: topInset + AppSizes.sm)),
          SliverToBoxAdapter(
            child: Column(
              children: <Widget>[
                SizedBox(
                  height: coverHeight,
                  child: Center(
                    child: SizedBox(
                      width: pageWidth,
                      height: coverHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: bone,
                          borderRadius: BorderRadius.circular(
                            AppSizes.heroCardRadius,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.xxl),
                _bone(width: 190, height: 26, radius: 8, color: bone),
                const SizedBox(height: AppSizes.sm),
                _bone(width: 140, height: 14, radius: 7, color: bone),
                const SizedBox(height: AppSizes.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _bone(width: 140, height: 52, radius: 26, color: bone),
                    const SizedBox(width: AppSizes.md),
                    _bone(width: 52, height: 52, radius: 26, color: bone),
                  ],
                ),
                const SizedBox(height: AppSizes.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(
                    7,
                    (int index) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _bone(width: 6, height: 6, radius: 3, color: bone),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.xxxl),
                const LatestSectionHeader(onViewAll: _ignore),
                const SizedBox(height: AppSizes.sm),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.pageHorizontalPadding,
              vertical: AppSizes.sm,
            ),
            sliver: SliverList.separated(
              itemCount: cardCount,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: AppSizes.sm),
              itemBuilder: (BuildContext context, int index) =>
                  LatestChapterCard(
                    key: ValueKey<String>('skeleton-card-$index'),
                    manga: manga,
                    skeleton: true,
                    onTap: _ignore,
                  ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height:
                  MediaQuery.paddingOf(context).bottom +
                  AppSizes.pageBottomInset +
                  AppSizes.lg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bone({
    required double width,
    required double height,
    required double radius,
    required Color color,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
