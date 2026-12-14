import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';

class ChaptersHeader extends StatelessWidget {
  const ChaptersHeader({
    required this.count,
    required this.descending,
    required this.onToggleSort,
    required this.onDownloadAll,
    super.key,
  });

  final int count;
  final bool descending;
  final VoidCallback onToggleSort;
  final VoidCallback onDownloadAll;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSizes.pageHorizontalPadding,
        end: AppSizes.sm,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: AppSizes.sectionAccentWidth,
            height: AppSizes.sectionAccentHeight,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Text(
            AppStrings.detailsChaptersCount(count),
            style: AppTextStyles.title.copyWith(
              fontSize: 18,
              color: scheme.onSurface,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onToggleSort,
            tooltip: AppStrings.detailsSort,
            icon: AnimatedRotation(
              turns: descending ? 0 : 0.5,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: Icon(
                PhosphorIconsRegular.arrowsDownUp,
                size: 20,
                color: scheme.onSurface,
              ),
            ),
          ),
          IconButton(
            onPressed: onDownloadAll,
            tooltip: AppStrings.detailsDownloadAll,
            icon: Icon(
              PhosphorIconsRegular.downloadSimple,
              size: 20,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
