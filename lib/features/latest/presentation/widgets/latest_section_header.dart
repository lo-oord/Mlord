import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';

class LatestSectionHeader extends StatelessWidget {
  const LatestSectionHeader({required this.onViewAll, super.key});

  final VoidCallback onViewAll;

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
            AppStrings.latestChapters,
            style: AppTextStyles.title.copyWith(
              fontSize: 19,
              color: scheme.onSurface,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              foregroundColor: scheme.primary,
              textStyle: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text(AppStrings.viewAll),
          ),
        ],
      ),
    );
  }
}
