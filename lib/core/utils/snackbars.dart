import 'package:material_ui/material_ui.dart';

import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import '../theme/app_text_styles.dart';

/// Floating "coming soon" snackbar used by unfinished actions.
void showComingSoonSnackBar(BuildContext context) {
  _show(
    context,
    message: AppStrings.comingSoon,
  );
}

/// Floating snackbar with a short message.
void showMessageSnackBar(BuildContext context, String message) {
  _show(context, message: message);
}

/// Floating snackbar with an undo action.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  _show(
    context,
    message: message,
    actionLabel: AppStrings.undo,
    onAction: onUndo,
  );
}

void _show(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTextStyles.label.copyWith(color: scheme.onSurface),
        ),
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: scheme.primary,
                onPressed: onAction ?? () {},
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
