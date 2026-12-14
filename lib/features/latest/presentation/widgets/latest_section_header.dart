import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Section title of the latest chapters list.
class LatestSectionHeader extends StatelessWidget {
  const LatestSectionHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSizes.pageHorizontalPadding,
        end: AppSizes.pageHorizontalPadding,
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
          Expanded(
            child: Text(
              context.l10n.latestChapters,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.title.copyWith(
                fontSize: 19,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
