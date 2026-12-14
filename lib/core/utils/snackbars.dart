import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../widgets/app_toast.dart';

/// Info toast used by unfinished actions.
void showComingSoonSnackBar(BuildContext context) {
  AppToast.info(context, context.l10n.comingSoon);
}

/// Short toast message.
void showMessageSnackBar(BuildContext context, String message) {
  AppToast.info(context, message);
}

/// Toast with a working undo action.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  AppToast.info(
    context,
    message,
    actionLabel: context.l10n.undo,
    onAction: onUndo,
  );
}
