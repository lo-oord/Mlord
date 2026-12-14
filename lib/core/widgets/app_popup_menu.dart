import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../constants/app_sizes.dart';
import '../theme/app_text_styles.dart';
import 'app_toast.dart';

class AppPopupAction {
  const AppPopupAction({
    required this.label,
    required this.icon,
    this.onSelected,
    this.danger = false,
    this.children,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onSelected;
  final bool danger;
  final List<AppPopupAction>? children;
}

/// Single owner of the popup overlay.
///
/// Root causes of the old overlap bugs: every call inserted a new overlay entry
/// even while another was open, entries outlived navigation, and placement was
/// estimated instead of measured. This controller keeps exactly one entry,
/// measures the menu before placing it, and closes on every exit path.
class PopupOverlayController {
  PopupOverlayController._();

  static final PopupOverlayController instance = PopupOverlayController._();

  final ValueNotifier<bool> visible = ValueNotifier<bool>(false);

  OverlayEntry? _entry;
  VoidCallback? _requestClose;
  Completer<void>? _completer;
  BackButtonDispatcher? _backDispatcher;
  bool _backAttached = false;

  bool get isOpen => _entry != null;

  /// Wired by the router so Android back closes the menu, not the page.
  set backButtonDispatcher(BackButtonDispatcher? value) =>
      _backDispatcher = value;

  Future<void> show({
    required BuildContext context,
    required Rect anchor,
    required List<AppPopupAction> actions,
    String? title,
  }) {
    final OverlayState overlay = Overlay.of(context, rootOverlay: true);
    _removeNow();

    final Completer<void> completer = Completer<void>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (BuildContext overlayContext) => _PopupLayer(
        anchor: anchor,
        actions: actions,
        title: title,
        onCloseRequested: (VoidCallback close) => _requestClose = close,
        onClosed: () => _finish(entry, completer),
      ),
    );

    _entry = entry;
    _completer = completer;
    final OverlayEntry? toastEntry = ToastHost.instance.overlayEntry;
    if (toastEntry != null && toastEntry.mounted) {
      overlay.insert(entry, below: toastEntry);
    } else {
      overlay.insert(entry);
    }
    visible.value = true;
    _attachBack();
    return completer.future;
  }

  /// Animated close for taps outside, back button and lifecycle changes.
  void dismiss() {
    if (_requestClose != null) {
      _requestClose!();
      return;
    }
    _removeNow();
  }

  /// Immediate close used when a new menu opens or the route changes.
  void dismissNow() => _removeNow();

  Future<bool> _handleBack() async {
    if (!isOpen) return false;
    dismiss();
    return true;
  }

  void _attachBack() {
    if (_backAttached) return;
    _backDispatcher?.addCallback(_handleBack);
    _backAttached = _backDispatcher != null;
  }

  void _detachBack() {
    if (!_backAttached) return;
    _backDispatcher?.removeCallback(_handleBack);
    _backAttached = false;
  }

  void _finish(OverlayEntry entry, Completer<void> completer) {
    if (entry.mounted) entry.remove();
    if (identical(_entry, entry)) {
      _entry = null;
      _requestClose = null;
      visible.value = false;
      _detachBack();
    }
    if (!completer.isCompleted) completer.complete();
  }

  void _removeNow() {
    final OverlayEntry? entry = _entry;
    final Completer<void>? completer = _completer;
    _entry = null;
    _requestClose = null;
    _completer = null;
    visible.value = false;
    _detachBack();
    if (entry != null && entry.mounted) entry.remove();
    if (completer != null && !completer.isCompleted) completer.complete();
  }
}

final Provider<PopupOverlayController> popupOverlayControllerProvider =
    Provider<PopupOverlayController>(
      (Ref ref) => PopupOverlayController.instance,
    );

/// Shows the shared floating menu anchored to [anchor].
Future<void> showAppPopupMenu({
  required BuildContext context,
  required Rect anchor,
  required List<AppPopupAction> actions,
  String? title,
}) {
  return PopupOverlayController.instance.show(
    context: context,
    anchor: anchor,
    actions: actions,
    title: title,
  );
}

class _PopupLayer extends StatefulWidget {
  const _PopupLayer({
    required this.anchor,
    required this.actions,
    required this.title,
    required this.onCloseRequested,
    required this.onClosed,
  });

  final Rect anchor;
  final List<AppPopupAction> actions;
  final String? title;
  final ValueChanged<VoidCallback> onCloseRequested;
  final VoidCallback onClosed;

  @override
  State<_PopupLayer> createState() => _PopupLayerState();
}

class _PopupLayerState extends State<_PopupLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
  )..forward();

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  List<AppPopupAction>? _submenuActions;
  String? _submenuTitle;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    widget.onCloseRequested(_close);
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _controller.reverse();
    widget.onClosed();
  }

  void _select(AppPopupAction action) {
    if (_closing) return;
    if (action.children != null) {
      setState(() {
        _submenuActions = action.children;
        _submenuTitle = action.label;
      });
      return;
    }
    _close();
    action.onSelected?.call();
  }

  void _goBack() {
    setState(() {
      _submenuActions = null;
      _submenuTitle = null;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final MediaQueryData media = MediaQuery.of(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final List<AppPopupAction> actions = _submenuActions ?? widget.actions;
    final String? title = _submenuTitle ?? widget.title;

    final double width = AppSizes.popupWidth
        .clamp(0, media.size.width - AppSizes.xxxl)
        .toDouble();
    final double safeTop = media.padding.top + AppSizes.sm;
    final double safeBottom =
        media.size.height -
        media.padding.bottom -
        AppSizes.navBarVisualHeight -
        AppSizes.md;

    final bool opensBelow =
        widget.anchor.bottom + AppSizes.sm <
        safeBottom - AppSizes.popupMinHeight;
    final Alignment scaleAlignment = Alignment(
      ((widget.anchor.center.dx / media.size.width) * 2 - 1).clamp(-1.0, 1.0),
      opensBelow ? -0.9 : 0.9,
    );

    final BorderRadius radius = BorderRadius.circular(AppSizes.popupRadius);

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: AnimatedBuilder(
              animation: _curve,
              builder: (BuildContext context, Widget? child) {
                return ColoredBox(
                  color: Colors.black.withValues(alpha: 0.26 * _curve.value),
                );
              },
            ),
          ),
        ),
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _PopupPositionDelegate(
              anchor: widget.anchor,
              width: width,
              safeTop: safeTop,
              safeBottom: safeBottom,
              rtl: rtl,
            ),
            child: SizedBox(
              width: width,
              child: FadeTransition(
                opacity: _curve,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1).animate(_curve),
                  alignment: scaleAlignment,
                  child: RepaintBoundary(
                    child: ClipRRect(
                      borderRadius: radius,
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Material(
                          type: MaterialType.transparency,
                          child: Container(
                            decoration: BoxDecoration(
                              color: scheme.surface.withValues(alpha: 0.96),
                              borderRadius: radius,
                              border: Border.all(
                                color: scheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: scheme.brightness == Brightness.dark
                                        ? 0.45
                                        : 0.15,
                                  ),
                                  blurRadius: 26,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            // The overlay sits above MaterialApp without a
                            // Material ancestor, so the text needs an explicit
                            // default style and decoration to avoid the yellow
                            // double underline of an unstyled Text.
                            child: DefaultTextStyle(
                              style: AppTextStyles.body.copyWith(
                                color: scheme.onSurface,
                                decoration: TextDecoration.none,
                              ),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSizes.xs,
                                ),
                                child: AnimatedSize(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  alignment: AlignmentDirectional.topStart,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      if (title != null)
                                        _MenuHeader(
                                          title: title,
                                          showBack: _submenuActions != null,
                                          onBack: _goBack,
                                        ),
                                      for (final AppPopupAction action
                                          in actions)
                                        _MenuRow(
                                          action: action,
                                          onTap: () => _select(action),
                                        ),
                                      const SizedBox(height: AppSizes.xs),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PopupPositionDelegate extends SingleChildLayoutDelegate {
  _PopupPositionDelegate({
    required this.anchor,
    required this.width,
    required this.safeTop,
    required this.safeBottom,
    required this.rtl,
  });

  final Rect anchor;
  final double width;
  final double safeTop;
  final double safeBottom;
  final bool rtl;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints(
      maxWidth: width,
      maxHeight: (safeBottom - safeTop).clamp(0, double.infinity),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final double maxLeft = size.width - childSize.width - AppSizes.lg;
    double left = rtl ? anchor.right - childSize.width : anchor.left;
    left = left.clamp(
      AppSizes.lg,
      maxLeft < AppSizes.lg ? AppSizes.lg : maxLeft,
    );

    final bool fitsBelow =
        anchor.bottom + AppSizes.sm + childSize.height <= safeBottom;
    final bool fitsAbove =
        anchor.top - AppSizes.sm - childSize.height >= safeTop;

    double top;
    if (fitsBelow) {
      top = anchor.bottom + AppSizes.sm;
    } else if (fitsAbove) {
      top = anchor.top - AppSizes.sm - childSize.height;
    } else {
      top = anchor.center.dy - childSize.height / 2;
      top = top.clamp(
        safeTop,
        (safeBottom - childSize.height).clamp(safeTop, safeBottom),
      );
    }
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_PopupPositionDelegate oldDelegate) {
    return oldDelegate.anchor != anchor ||
        oldDelegate.width != width ||
        oldDelegate.safeTop != safeTop ||
        oldDelegate.safeBottom != safeBottom ||
        oldDelegate.rtl != rtl;
  }
}

class _MenuHeader extends StatelessWidget {
  const _MenuHeader({
    required this.title,
    required this.showBack,
    required this.onBack,
  });

  final String title;
  final bool showBack;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.xs),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSizes.xs,
        AppSizes.xs,
        AppSizes.lg,
        AppSizes.xs,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          if (showBack)
            IconButton(
              onPressed: onBack,
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                minimumSize: const Size.square(36),
                padding: EdgeInsets.zero,
              ),
              icon: Icon(
                rtl
                    ? PhosphorIconsRegular.caretRight
                    : PhosphorIconsRegular.caretLeft,
                size: AppSizes.popupIconSize,
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            const SizedBox(width: AppSizes.md),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.action, required this.onTap});

  final AppPopupAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color color = action.danger
        ? scheme.error.withValues(alpha: 0.9)
        : scheme.onSurface;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        splashColor: scheme.primary.withValues(alpha: 0.08),
        highlightColor: scheme.onSurface.withValues(alpha: 0.05),
        child: SizedBox(
          height: AppSizes.popupRowHeight,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSizes.lg,
              end: AppSizes.lg,
            ),
            child: Row(
              children: <Widget>[
                Icon(action.icon, size: AppSizes.popupIconSize, color: color),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Text(
                    action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: color,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                if (action.children != null)
                  Icon(
                    rtl
                        ? PhosphorIconsRegular.caretLeft
                        : PhosphorIconsRegular.caretRight,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
