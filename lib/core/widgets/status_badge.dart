import 'package:material_ui/material_ui.dart';
import '../l10n/l10n.dart';

import '../constants/app_sizes.dart';
import '../domain/manga_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.status, this.showDot = true, super.key});

  final MangaStatus status;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = statusLabelAndColor(context, status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.xs + 1,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSizes.xs + 2),
          ],
          Text(
            label,
            style: AppTextStyles.label.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

(String, Color) statusLabelAndColor(
  BuildContext context,
  MangaStatus status,
) {
  return switch (status) {
    MangaStatus.ongoing => (context.l10n.statusOngoing, AppColors.statusOngoing),
    MangaStatus.completed => (
        context.l10n.statusCompleted,
        AppColors.statusCompleted
      ),
    MangaStatus.hiatus => (context.l10n.statusHiatus, AppColors.statusHiatus),
  };
}
