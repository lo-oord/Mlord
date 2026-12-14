import 'package:material_ui/material_ui.dart';

import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import '../theme/app_text_styles.dart';

/// Soft empty state used by the placeholder tabs.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({required this.icon, required this.description, super.key});

  final IconData icon;
  final String description;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surfaceContainerHigh,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Icon(
            icon,
            size: 40,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
          ),
        ),
        const SizedBox(height: AppSizes.xxl),
        Text(
          AppStrings.comingSoon,
          style: AppTextStyles.title.copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: AppSizes.sm),
        Text(
          description,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Shared page body: large title, then centered content.
class AppPageScaffold extends StatelessWidget {
  const AppPageScaffold({
    required this.title,
    required this.emptyStateIcon,
    required this.emptyStateDescription,
    super.key,
  });

  final String title;
  final IconData emptyStateIcon;
  final String emptyStateDescription;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pageHorizontalPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SizedBox(height: AppSizes.lg),
            Text(
              title,
              style: AppTextStyles.display.copyWith(color: scheme.onSurface),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(
                    bottom: AppSizes.pageBottomInset,
                  ),
                  child: AppEmptyState(
                    icon: emptyStateIcon,
                    description: emptyStateDescription,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

