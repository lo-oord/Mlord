import 'package:material_ui/material_ui.dart';

import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import '../domain/manga_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.status, this.showDot = true, super.key});

  final MangaStatus status;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = statusLabelAndColor(status);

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

(String, Color) statusLabelAndColor(MangaStatus status) {
  return switch (status) {
    MangaStatus.ongoing => (AppStrings.statusOngoing, AppColors.statusOngoing),
    MangaStatus.completed => (
        AppStrings.statusCompleted,
        AppColors.statusCompleted
      ),
    MangaStatus.hiatus => (AppStrings.statusHiatus, AppColors.statusHiatus),
  };
}
