import 'package:material_ui/material_ui.dart';

import 'app_popup_menu.dart';
import 'app_toast.dart';

/// Closes popups and toasts on scroll, rotation and when the app leaves the
/// foreground.
class OverlayActivityDismisser extends StatefulWidget {
  const OverlayActivityDismisser({required this.child, super.key});

  final Widget child;

  @override
  State<OverlayActivityDismisser> createState() =>
      _OverlayActivityDismisserState();
}

class _OverlayActivityDismisserState extends State<OverlayActivityDismisser>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    PopupOverlayController.instance.dismissNow();
    ToastHost.instance.dismiss();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      PopupOverlayController.instance.dismissNow();
      ToastHost.instance.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification is ScrollStartNotification &&
            notification.dragDetails != null) {
          PopupOverlayController.instance.dismiss();
          ToastHost.instance.dismiss();
        }
        return false;
      },
      child: widget.child,
    );
  }
}
