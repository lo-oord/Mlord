import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// One decimal place with localized digits.
String formatOneDecimal(BuildContext context, double value) {
  final MaterialLocalizations material = MaterialLocalizations.of(context);
  final int whole = value.floor();
  final int tenth = ((value - whole) * 10).floor().clamp(0, 9);
  return '${material.formatDecimal(whole)}.${material.formatDecimal(tenth)}';
}

/// Reads as MB or GB depending on size.
String formatBytes(BuildContext context, int bytes) {
  const double mb = 1024 * 1024;
  const double gb = 1024 * 1024 * 1024;
  if (bytes >= gb) {
    return context.l10n.sizeGb(formatOneDecimal(context, bytes / gb));
  }
  return context.l10n.sizeMb(formatOneDecimal(context, bytes / mb));
}
