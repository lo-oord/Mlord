import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../tokens/app_tokens.dart';
import 'app_colors.dart';
import 'app_semantic_colors.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  /// Dark theme, or true-black AMOLED surfaces when [amoled] is set.
  static ThemeData dark({bool amoled = false}) {
    final ColorScheme scheme = _scheme(
      brightness: Brightness.dark,
      background: amoled ? AppColors.amoledBackground : AppColors.darkBackground,
      surface: amoled ? AppColors.amoledSurface : AppColors.darkSurface,
      surfaceHigh:
          amoled ? AppColors.amoledSurfaceHigh : AppColors.darkSurfaceHigh,
      outline: amoled ? AppColors.amoledOutline : AppColors.darkOutline,
      text: AppColors.darkText,
      muted: AppColors.darkTextMuted,
    );
    return _base(
      scheme,
      amoled ? AppSemanticColors.amoled : AppSemanticColors.dark,
    );
  }

  static ThemeData get light {
    final ColorScheme scheme = _scheme(
      brightness: Brightness.light,
      background: AppColors.lightBackground,
      surface: AppColors.lightSurface,
      surfaceHigh: AppColors.lightSurfaceHigh,
      outline: AppColors.lightOutline,
      text: AppColors.lightText,
      muted: AppColors.lightTextMuted,
    );
    return _base(scheme, AppSemanticColors.light);
  }

  static SystemUiOverlayStyle overlayStyle({required bool isDark}) =>
      isDark ? AppColors.darkOverlay : AppColors.lightOverlay;

  static ColorScheme _scheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color surfaceHigh,
    required Color outline,
    required Color text,
    required Color muted,
  }) {
    return ColorScheme(
      brightness: brightness,
      primary: AppColors.brand,
      onPrimary: Colors.white,
      primaryContainer: AppColors.brandDeep,
      onPrimaryContainer: Colors.white,
      secondary: AppColors.brandSoft,
      onSecondary: Colors.white,
      secondaryContainer: surfaceHigh,
      onSecondaryContainer: text,
      tertiary: AppColors.brandSoft,
      onTertiary: Colors.white,
      error: const Color(0xFFE5484D),
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      onSurfaceVariant: muted,
      surfaceContainerLowest: background,
      surfaceContainerLow: surface,
      surfaceContainer: surfaceHigh,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHigh,
      outline: outline,
      outlineVariant: outline,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: text,
      onInverseSurface: background,
      inversePrimary: AppColors.brandDeep,
    );
  }

  static ThemeData _base(ColorScheme scheme, AppSemanticColors semantic) {
    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      textTheme:
          AppTextStyles.textTheme(scheme.onSurface, scheme.onSurfaceVariant),
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<dynamic>>[semantic],
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle:
            overlayStyle(isDark: scheme.brightness == Brightness.dark),
        titleTextStyle: AppTextStyles.headline.copyWith(color: scheme.onSurface),
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
      dividerColor: scheme.outlineVariant,
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.xl)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
