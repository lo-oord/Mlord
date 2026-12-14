import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: onToggleSort,
      child: Padding(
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
            Tooltip(
              message: context.l10n.detailsSortHint,
              child: Text(
                context.l10n.detailsChaptersCount(count),
                style: AppTextStyles.title.copyWith(
                  fontSize: 18,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: onToggleSort,
              tooltip: context.l10n.detailsSort,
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
              tooltip: context.l10n.detailsDownloadAll,
              icon: Icon(
                PhosphorIconsRegular.downloadSimple,
                size: 20,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
