import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/library_section.dart';
import '../library_section_labels.dart';

class LibraryTabs extends StatelessWidget {
  const LibraryTabs({
    required this.selectedIndex,
    required this.counts,
    required this.onSelected,
    this.savedCount = 0,
    this.savedSelected = false,
    this.onSavedSelected,
    super.key,
  });

  final int selectedIndex;
  final Map<LibrarySection, int> counts;
  final ValueChanged<int> onSelected;

  /// Extra tab of the works saved on this device.
  final int savedCount;
  final bool savedSelected;
  final VoidCallback? onSavedSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pageHorizontalPadding,
        vertical: AppSizes.sm,
      ),
      child: Row(
        children: <Widget>[
          for (int index = 0; index < LibrarySection.values.length; index++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSizes.sm),
              child: _Tab(
                section: LibrarySection.values[index],
                count: counts[LibrarySection.values[index]] ?? 0,
                selected: index == selectedIndex,
                onTap: () => onSelected(index),
              ),
            ),
          if (onSavedSelected != null)
            _SavedTab(
              count: savedCount,
              selected: savedSelected,
              onTap: onSavedSelected!,
            ),
        ],
      ),
    );
  }
}

class _SavedTab extends StatelessWidget {
  const _SavedTab({
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.md,
            vertical: AppSizes.sm,
          ),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                PhosphorIconsRegular.downloadSimple,
                size: 14,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSizes.xs + 2),
              Text(
                l10n.downloadsLibraryTab,
                style: AppTextStyles.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? scheme.primary.withValues(alpha: 0.2)
                      : scheme.onSurface.withValues(alpha: 0.07),
                ),
                child: Text(
                  '$count',
                  style: AppTextStyles.label.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.section,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final LibrarySection section;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.md,
            vertical: AppSizes.sm,
          ),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                section.icon,
                size: 14,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSizes.xs + 2),
              Text(
                section.label(context.l10n),
                style: AppTextStyles.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? scheme.primary.withValues(alpha: 0.2)
                      : scheme.onSurface.withValues(alpha: 0.07),
                ),
                child: Text(
                  '$count',
                  style: AppTextStyles.label.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
