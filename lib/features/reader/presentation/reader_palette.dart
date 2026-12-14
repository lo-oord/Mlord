import 'package:material_ui/material_ui.dart';

import '../../settings/domain/app_settings.dart';

/// Colors of the reader canvas. Chrome colors still come from the theme.
class ReaderPalette {
  const ReaderPalette({
    required this.background,
    required this.foreground,
    required this.subtle,
    required this.isDark,
  });

  factory ReaderPalette.of(ReaderBackground background) {
    return switch (background) {
      ReaderBackground.black => const ReaderPalette(
          background: Colors.black,
          foreground: Colors.white,
          subtle: Color(0xFF9AA1AE),
          isDark: true,
        ),
      ReaderBackground.darkGray => const ReaderPalette(
          background: Color(0xFF17191F),
          foreground: Color(0xFFF0F2F5),
          subtle: Color(0xFF9AA1AE),
          isDark: true,
        ),
      ReaderBackground.white => const ReaderPalette(
          background: Colors.white,
          foreground: Color(0xFF14151A),
          subtle: Color(0xFF5F6470),
          isDark: false,
        ),
    };
  }

  final Color background;
  final Color foreground;
  final Color subtle;
  final bool isDark;
}
