import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../l10n/l10n.dart';

import '../constants/app_sizes.dart';
import '../theme/app_text_styles.dart';

/// Quiet error or empty state with an optional retry button.
class AppStateView extends StatelessWidget {
  const AppStateView({
    required this.icon,
    required this.title,
    required this.description,
    this.onRetry,
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surfaceContainerHigh,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Icon(icon, size: 38, color: scheme.primary),
        ),
        const SizedBox(height: AppSizes.xl),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.title.copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: AppSizes.sm),
        Text(
          description,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (onRetry != null) ...<Widget>[
          const SizedBox(height: AppSizes.xl),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 18),
            label: Text(context.l10n.retry),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.xl,
                vertical: AppSizes.md,
              ),
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ],
    );
  }
}
