import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Colors sampled from the Mlord icon.
abstract final class AppColors {
  // Brand
  static const Color brand = Color(0xFFF2142B);
  static const Color brandSoft = Color(0xFFFF5D6B);
  static const Color brandDeep = Color(0xFFAD0C1C);

  // Dark theme
  static const Color darkBackground = Color(0xFF0B0C10);
  static const Color darkSurface = Color(0xFF14161C);
  static const Color darkSurfaceHigh = Color(0xFF1B1E26);
  static const Color darkOutline = Color(0xFF2B3039);
  static const Color darkText = Color(0xFFF5F6F8);
  static const Color darkTextMuted = Color(0xFF9AA1AE);

  // AMOLED
  static const Color amoledBackground = Color(0xFF000000);
  static const Color amoledSurface = Color(0xFF0A0A0C);
  static const Color amoledSurfaceHigh = Color(0xFF141417);
  static const Color amoledOutline = Color(0xFF242429);

  // Light theme
  static const Color lightBackground = Color(0xFFFAF9FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceHigh = Color(0xFFF1EFF3);
  static const Color lightOutline = Color(0xFFE1DDE4);
  static const Color lightText = Color(0xFF14151A);
  static const Color lightTextMuted = Color(0xFF5F6470);

  // Status and accents
  static const Color statusOngoing = Color(0xFF3FBF7F);
  static const Color statusCompleted = Color(0xFF4C8DFF);
  static const Color statusHiatus = Color(0xFF8A90A0);
  static const Color gold = Color(0xFFFFC24B);

  // Splash
  static const Color splashBackground = darkBackground;

  static const SystemUiOverlayStyle darkOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static const SystemUiOverlayStyle lightOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  );
}
