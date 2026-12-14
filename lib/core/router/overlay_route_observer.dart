import 'package:material_ui/material_ui.dart';

import '../widgets/app_popup_menu.dart';
import '../widgets/app_toast.dart';

/// Closes floating UI when the user changes page.
class OverlayDismissObserver extends NavigatorObserver {
  void _dismiss() {
    PopupOverlayController.instance.dismiss();
    ToastHost.instance.dismiss();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _dismiss();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _dismiss();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _dismiss();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _dismiss();
}
