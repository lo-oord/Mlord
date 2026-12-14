import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

/// One scroll feel for the whole app: no stretch, no glow and no bounce.
///
/// Every scrollable inside the app inherits this behaviour, so lists, the
/// carousel, the reader and the sheets all clamp at their edges.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };
}
