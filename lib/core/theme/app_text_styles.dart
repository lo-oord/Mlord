import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typography built on the bundled IBM Plex Sans Arabic family.
abstract final class AppTextStyles {
  static const String _family = 'IBMPlexSansArabic';

  static const TextStyle display = TextStyle(
    fontFamily: _family,
    fontSize: 32,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: _family,
    fontSize: 26,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static const TextStyle title = TextStyle(
    fontFamily: _family,
    fontSize: 18,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    fontFamily: _family,
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _family,
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
  );

  static TextTheme textTheme(Color text, Color muted) {
    return TextTheme(
      displaySmall: display.copyWith(color: text),
      headlineMedium: headline.copyWith(color: text),
      headlineSmall: headline.copyWith(color: text, fontSize: 22),
      titleLarge: title.copyWith(color: text),
      titleMedium: title.copyWith(color: text, fontSize: 16),
      bodyLarge: body.copyWith(color: text),
      bodyMedium: body.copyWith(color: muted),
      labelLarge: label.copyWith(color: text),
      labelMedium: label.copyWith(color: muted),
    );
  }

  static const TextStyle wordmark = TextStyle(
    fontFamily: _family,
    fontSize: 30,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 6,
    color: AppColors.brand,
  );
}
