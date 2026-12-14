import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/app_shimmer.dart';

/// Skeleton that keeps the same sizes as the loaded content.
class LatestSkeleton extends StatelessWidget {
  const LatestSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double pageWidth = width * AppSizes.heroViewportFraction;
    final double coverHeight = pageWidth * 3 / 2;
    final double topInset = MediaQuery.paddingOf(context).top;

    return AppShimmer(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverToBoxAdapter(child: SizedBox(height: topInset + AppSizes.sm)),
          SliverToBoxAdapter(
            child: Column(
              children: <Widget>[
                SizedBox(
                  width: pageWidth,
                  height: coverHeight,
                  child: ShimmerBlock(
                    width: pageWidth,
                    height: coverHeight,
                    radius: AppSizes.heroCardRadius,
                  ),
                ),
                const SizedBox(height: AppSizes.xxl),
                const ShimmerBlock(width: 190, height: 26, radius: 8),
                const SizedBox(height: AppSizes.sm),
                const ShimmerBlock(width: 140, height: 14, radius: 7),
                const SizedBox(height: AppSizes.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const <Widget>[
                    ShimmerBlock(width: 140, height: 52, radius: 26),
                    SizedBox(width: AppSizes.md),
                    ShimmerBlock(width: 52, height: 52, radius: 26),
                  ],
                ),
                const SizedBox(height: AppSizes.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(
                    7,
                    (int index) => const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3),
                      child: ShimmerBlock(width: 6, height: 6, radius: 3),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.xxxl),
                const _HeaderSkeleton(),
                const SizedBox(height: AppSizes.sm),
                const _CardSkeleton(),
                const _CardSkeleton(),
                const _CardSkeleton(),
                SizedBox(height: MediaQuery.paddingOf(context).bottom + 160),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.pageHorizontalPadding,
      ),
      child: Row(
        children: <Widget>[
          ShimmerBlock(width: 4, height: 22, radius: 2),
          SizedBox(width: AppSizes.md),
          ShimmerBlock(width: 120, height: 20, radius: 6),
          Spacer(),
          ShimmerBlock(width: 64, height: 16, radius: 6),
        ],
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pageHorizontalPadding,
        vertical: AppSizes.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const <Widget>[
          ShimmerBlock(
            width: AppSizes.latestCardCoverWidth,
            height: AppSizes.latestCardCoverWidth * 3 / 2,
            radius: AppSizes.latestCardCoverRadius,
          ),
          SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ShimmerBlock(width: 180, height: 16, radius: 6),
                SizedBox(height: AppSizes.sm),
                ShimmerBlock(width: 120, height: 12, radius: 6),
                SizedBox(height: AppSizes.md),
                ShimmerBlock(width: 150, height: 20, radius: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
