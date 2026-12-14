import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../constants/app_sizes.dart';
import '../theme/app_text_styles.dart';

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

/// Floating menu anchored to a widget rect. Opens a submenu inside the same
/// window when an action has children.
Future<void> showAppPopupMenu({
  required BuildContext context,
  required Rect anchor,
  required List<AppPopupAction> actions,
  String? title,
}) {
  final OverlayState overlay = Overlay.of(context, rootOverlay: true);
  final Completer<void> completer = Completer<void>();
  late final OverlayEntry entry;

  void remove() {
    if (entry.mounted) entry.remove();
    if (!completer.isCompleted) completer.complete();
  }

  entry = OverlayEntry(
    builder: (BuildContext overlayContext) => _AppPopupLayer(
      anchor: anchor,
      actions: actions,
      title: title,
      onDismiss: remove,
    ),
  );
  overlay.insert(entry);
  return completer.future;
}

class _AppPopupLayer extends StatefulWidget {
  const _AppPopupLayer({
    required this.anchor,
    required this.actions,
    required this.title,
    required this.onDismiss,
  });

  final Rect anchor;
  final List<AppPopupAction> actions;
  final String? title;
  final VoidCallback onDismiss;

  @override
  State<_AppPopupLayer> createState() => _AppPopupLayerState();
}

class _AppPopupLayerState extends State<_AppPopupLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
  )..forward();

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  List<AppPopupAction>? _submenuActions;
  String? _submenuTitle;
  bool _closing = false;

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _controller.reverse();
    widget.onDismiss();
  }

  void _select(AppPopupAction action) {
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MediaQueryData media = MediaQuery.of(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final List<AppPopupAction> actions = _submenuActions ?? widget.actions;
    final String? title = _submenuTitle ?? widget.title;

    final double width = AppSizes.popupWidth
        .clamp(0, media.size.width - AppSizes.xxl * 2)
        .toDouble();
    final double estimatedHeight = (actions.length * 48) +
        AppSizes.sm * 2 +
        (title != null ? 40 : 0) -
        (_submenuActions != null ? 0 : 0);

    final double safeTop = media.padding.top + AppSizes.sm;
    final double safeBottom =
        media.size.height - media.padding.bottom - AppSizes.sm;

    double left = rtl ? widget.anchor.right - width : widget.anchor.left;
    left = left.clamp(AppSizes.lg, media.size.width - width - AppSizes.lg);

    final bool opensBelow =
        widget.anchor.bottom + estimatedHeight + AppSizes.sm <= safeBottom ||
            widget.anchor.top - estimatedHeight - AppSizes.sm < safeTop;
    double top = opensBelow
        ? widget.anchor.bottom + AppSizes.sm
        : widget.anchor.top - estimatedHeight - AppSizes.sm;
    top = top.clamp(safeTop, safeBottom - estimatedHeight);

    final Alignment scaleAlignment = Alignment(
      rtl ? 0.6 : -0.6,
      opensBelow ? -0.8 : 0.8,
    );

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
                  color: Colors.black.withValues(alpha: 0.28 * _curve.value),
                );
              },
            ),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: width,
          child: FadeTransition(
            opacity: _curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1).animate(_curve),
              alignment: scaleAlignment,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.popupRadius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(AppSizes.popupRadius),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.5),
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
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: media.size.height - safeTop - safeBottom,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSizes.sm,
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
                                  onBack: () => setState(() {
                                    _submenuActions = null;
                                    _submenuTitle = null;
                                  }),
                                ),
                              for (final AppPopupAction action in actions)
                                _MenuRow(
                                  action: action,
                                  onTap: () => _select(action),
                                ),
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
      ],
    );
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

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSizes.md,
        AppSizes.xs,
        AppSizes.md,
        AppSizes.sm,
      ),
      child: Row(
        children: <Widget>[
          if (showBack)
            IconButton(
              onPressed: onBack,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                PhosphorIconsRegular.caretLeft,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
            ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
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
    final Color color = action.danger ? scheme.error : scheme.onSurface;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.lg,
          vertical: AppSizes.md + 1,
        ),
        child: Row(
          children: <Widget>[
            Icon(action.icon, size: 18, color: color),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Text(
                action.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  fontSize: 13,
                  color: color,
                ),
              ),
            ),
            if (action.children != null)
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}
