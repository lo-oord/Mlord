import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/l10n.dart';

/// Opens the system share sheet with a short text about one work.
Future<void> shareWork(
  BuildContext context, {
  required String title,
}) async {
  final String text = context.l10n.shareWorkText(title);
  try {
    await SharePlus.instance.share(ShareParams(text: text));
  } on Object {
    // A device without a share sheet keeps the app on the same page.
  }
}
