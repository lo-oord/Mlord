import 'package:material_ui/material_ui.dart';

import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import '../theme/app_text_styles.dart';

/// Floating "coming soon" snackbar used by unfinished actions.
void showComingSoonSnackBar(BuildContext context) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.comingSoon,
          style: AppTextStyles.label.copyWith(color: scheme.onSurface),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surfaceContainerHigh,
        elevation: 0,
        shape: const StadiumBorder(),
        margin: const EdgeInsets.fromLTRB(
          AppSizes.xxl,
          AppSizes.sm,
          AppSizes.xxl,
          AppSizes.pageBottomInset,
        ),
      ),
    );
}
