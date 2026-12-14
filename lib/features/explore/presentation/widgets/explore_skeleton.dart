import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/app_shimmer.dart';

class ExploreSkeleton extends StatelessWidget {
  const ExploreSkeleton({this.count = 6, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Column(
        children: <Widget>[
          for (int index = 0; index < count; index++)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pageHorizontalPadding,
                vertical: AppSizes.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(height: AppSizes.sm),
                        ShimmerBlock(width: 190, height: 16, radius: 6),
                        SizedBox(height: AppSizes.sm),
                        ShimmerBlock(width: 110, height: 12, radius: 6),
                        SizedBox(height: AppSizes.md),
                        ShimmerBlock(width: 150, height: 20, radius: 10),
                      ],
                    ),
                  ),
                  SizedBox(width: AppSizes.lg),
                  ShimmerBlock(
                    width: AppSizes.tileCoverWidth,
                    height: AppSizes.tileCoverWidth * 3 / 2,
                    radius: AppSizes.tileCoverRadius,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
