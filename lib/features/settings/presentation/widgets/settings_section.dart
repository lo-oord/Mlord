import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Small muted title above a rounded card that groups settings rows.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    this.description,
    this.footer,
    super.key,
  });

  final String title;
  final String? description;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextStyle mutedStyle = AppTextStyles.label.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSizes.sm,
            bottom: AppSizes.sm,
          ),
          child: Text(
            title,
            style: mutedStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        if (description != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSizes.sm,
              end: AppSizes.sm,
              bottom: AppSizes.md,
            ),
            child: Text(description!, style: mutedStyle),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(AppSizes.settingsCardRadius),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.settingsCardRadius),
            child: Column(
              children: <Widget>[
                for (int index = 0; index < children.length; index++) ...[
                  if (index > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: AppSizes.lg +
                          AppSizes.settingsIconBox +
                          AppSizes.md,
                      endIndent: AppSizes.lg,
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  children[index],
                ],
              ],
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSizes.sm,
              end: AppSizes.sm,
              top: AppSizes.sm,
            ),
            child: footer,
          ),
      ],
    );
  }
}
