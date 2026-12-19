import 'dart:ui' show FontFeature;

import 'package:material_ui/material_ui.dart';

/// Typography built on the bundled IBM Plex families.
///
/// IBM Plex Sans Arabic carries the Arabic and Latin text; IBM Plex Sans is
/// the fallback for Latin-only glyphs and symbols. Numbers use tabular
/// figures so counters and sizes do not jump when values change.
abstract final class AppTextStyles {
  static const String _family = 'IBMPlexSansArabic';
  static const List<String> _fallback = <String>['IBMPlexSans'];
  static const List<FontFeature> tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const TextStyle display = TextStyle(
    fontFamily: _family,
    fontFamilyFallback: _fallback,
    fontSize: 32,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: _family,
    fontFamilyFallback: _fallback,
    fontSize: 26,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static const TextStyle title = TextStyle(
    fontFamily: _family,
    fontFamilyFallback: _fallback,
    fontSize: 18,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    fontFamily: _family,
    fontFamilyFallback: _fallback,
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _family,
    fontFamilyFallback: _fallback,
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
    fontFeatures: tabular,
  );

  /// Latin-first family for emails, handles and codes typed in LTR fields.
  static const TextStyle latin = TextStyle(
    fontFamily: 'IBMPlexSans',
    fontFamilyFallback: <String>[_family],
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );

  static TextTheme textTheme(Color text, Color muted) {
    return TextTheme(
      displayLarge: display.copyWith(color: text, fontSize: 40),
      displayMedium: display.copyWith(color: text, fontSize: 36),
      displaySmall: display.copyWith(color: text),
      headlineLarge: headline.copyWith(color: text, fontSize: 30),
      headlineMedium: headline.copyWith(color: text),
      headlineSmall: headline.copyWith(color: text, fontSize: 22),
      titleLarge: title.copyWith(color: text),
      titleMedium: title.copyWith(color: text, fontSize: 16),
      titleSmall: title.copyWith(color: text, fontSize: 14),
      bodyLarge: body.copyWith(color: text),
      bodyMedium: body.copyWith(color: muted),
      bodySmall: body.copyWith(color: muted, fontSize: 12.5),
      labelLarge: label.copyWith(color: text),
      labelMedium: label.copyWith(color: muted),
      labelSmall: label.copyWith(color: muted, fontSize: 11.5),
    );
  }
}
