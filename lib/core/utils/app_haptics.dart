import 'package:flutter/services.dart';

/// Light tap feedback used across the app.
abstract final class AppHaptics {
  static Future<void> tap() => HapticFeedback.selectionClick();

  static Future<void> medium() => HapticFeedback.mediumImpact();

  static Future<void> success() => HapticFeedback.lightImpact();

  static Future<void> error() => HapticFeedback.heavyImpact();
}
