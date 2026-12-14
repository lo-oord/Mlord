import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/manga_details.dart';

class DetailsStatusBadge extends StatelessWidget {
  const DetailsStatusBadge({required this.status, super.key});

  final MangaStatus status;

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (status) {
      MangaStatus.ongoing => (AppStrings.detailsStatusOngoing, AppColors.statusOngoing),
      MangaStatus.completed => (
          AppStrings.detailsStatusCompleted,
          AppColors.statusCompleted
        ),
      MangaStatus.hiatus => (AppStrings.detailsStatusHiatus, AppColors.statusHiatus),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.xs + 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTextStyles.label.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
