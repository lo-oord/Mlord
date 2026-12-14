import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/app_shimmer.dart';

class MangaDetailsSkeleton extends StatelessWidget {
  const MangaDetailsSkeleton({required this.headerHeight, super.key});

  final double headerHeight;

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;

    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: topInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: headerHeight,
              width: double.infinity,
              child: const ShimmerBlock(
                width: double.infinity,
                height: double.infinity,
                radius: 0,
              ),
            ),
            const SizedBox(height: AppSizes.xxl),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pageHorizontalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: const <Widget>[
                      ShimmerBlock(width: 48, height: 48, radius: 24),
                      SizedBox(width: AppSizes.sm),
                      ShimmerBlock(width: 48, height: 48, radius: 24),
                      SizedBox(width: AppSizes.sm),
                      ShimmerBlock(width: 48, height: 48, radius: 24),
                      Spacer(),
                      ShimmerBlock(width: 160, height: 48, radius: 24),
                    ],
                  ),
                  const SizedBox(height: AppSizes.xxl),
                  Row(
                    children: const <Widget>[
                      ShimmerBlock(width: 72, height: 32, radius: 16),
                      SizedBox(width: AppSizes.sm),
                      ShimmerBlock(width: 64, height: 32, radius: 16),
                      SizedBox(width: AppSizes.sm),
                      ShimmerBlock(width: 88, height: 32, radius: 16),
                    ],
                  ),
                  const SizedBox(height: AppSizes.lg),
                  const ShimmerBlock(width: 320, height: 14, radius: 6),
                  const SizedBox(height: AppSizes.sm),
                  const ShimmerBlock(width: 280, height: 14, radius: 6),
                  const SizedBox(height: AppSizes.xl),
                  const ShimmerBlock(width: double.infinity, height: 200, radius: 22),
                  const SizedBox(height: AppSizes.xxl),
                  const ShimmerBlock(width: 150, height: 22, radius: 8),
                  const SizedBox(height: AppSizes.lg),
                  for (int index = 0; index < 3; index++)
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppSizes.sm),
                      child: ShimmerBlock(width: double.infinity, height: 92, radius: 16),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
