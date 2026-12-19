import 'package:material_ui/material_ui.dart';

/// Design tokens shared by every feature. Phase 1 keeps the current visual
/// values so screens do not change; new code should read these instead of
/// writing raw numbers.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;
}

abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;
  static const double full = 999;

  static BorderRadius circular(double value) => BorderRadius.circular(value);
  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius sheet =
      BorderRadius.vertical(top: Radius.circular(xl));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(full));
}

abstract final class AppBorder {
  static const double hairline = 1;
  static const double focus = 1.6;
  static const double selected = 2;
  static const double thick = 2.5;
}

abstract final class AppIconSize {
  static const double xs = 14;
  static const double sm = 18;
  static const double md = 22;
  static const double lg = 28;
  static const double xl = 38;
  static const double xxl = 48;
}

abstract final class AppTouch {
  static const double minTarget = 48;
  static const double buttonHeight = 48;
  static const double chipHeight = 36;
}

abstract final class AppOpacity {
  static const double disabled = 0.45;
  static const double hint = 0.6;
  static const double overlay = 0.72;
  static const double subtle = 0.08;
  static const double faint = 0.25;
}

abstract final class AppDurations {
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration page = Duration(milliseconds: 280);
  static const Duration theme = Duration(milliseconds: 320);
  static const Duration splash = Duration(milliseconds: 2200);
}

abstract final class AppCurves {
  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubic;
  static const Curve enter = Curves.easeOut;
  static const Curve exit = Curves.easeIn;
}

abstract final class AppElevation {
  static const double none = 0;
  static const double card = 0;
  static const double popup = 8;

  static const List<BoxShadow> popupShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}
