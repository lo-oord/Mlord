import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Three equal user stats with thin vertical separators.
class StatsCard extends StatelessWidget {
  const StatsCard({
    required this.readingMinutes,
    required this.chaptersRead,
    required this.streakDays,
    super.key,
  });

  final int readingMinutes;
  final int chaptersRead;
  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppSizes.statsRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            _StatCell(
              icon: PhosphorIconsRegular.clock,
              value: readingMinutes,
              label: l10n.settingsStatsReadingTime,
            ),
            _divider(scheme),
            _StatCell(
              icon: PhosphorIconsRegular.bookOpen,
              value: chaptersRead,
              label: l10n.settingsStatsChapters,
            ),
            _divider(scheme),
            _StatCell(
              icon: PhosphorIconsFill.flame,
              value: streakDays,
              label: l10n.settingsStatsStreak,
              iconColor: AppColors.brand,
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(ColorScheme scheme) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(vertical: AppSizes.xs),
      color: scheme.outlineVariant,
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.icon,
    required this.value,
    required this.label,
    this.iconColor,
  });

  final IconData icon;
  final int value;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MaterialLocalizations material = MaterialLocalizations.of(context);

    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 17, color: iconColor ?? scheme.onSurfaceVariant),
          const SizedBox(height: AppSizes.sm),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, int current, Widget? child) {
              return Text(
                material.formatDecimal(current),
                style: AppTextStyles.title.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label.copyWith(
              fontSize: 11.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
