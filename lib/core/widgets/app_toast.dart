import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../constants/app_sizes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum AppToastType { success, info, warning, error }

/// Compact bottom message that floats above the navigation bar.
///
/// There is one host at a time: a new message replaces the current one, and
/// the same text within two seconds restarts the timer instead of stacking.
abstract final class AppToast {
  static void success(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) => _show(context, message, AppToastType.success, actionLabel, onAction);

  static void info(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) => _show(context, message, AppToastType.info, actionLabel, onAction);

  static void warning(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) => _show(context, message, AppToastType.warning, actionLabel, onAction);

  static void error(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) => _show(context, message, AppToastType.error, actionLabel, onAction);

  static void dismiss() => ToastHost.instance.dismiss();

  static void _show(
    BuildContext context,
    String message,
    AppToastType type,
    String? actionLabel,
    VoidCallback? onAction,
  ) {
    ToastHost.instance.show(
      context,
      message: message,
      type: type,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

class ToastHost {
  ToastHost._();

  static final ToastHost instance = ToastHost._();

  OverlayEntry? _entry;
  OverlayEntry? get overlayEntry => _entry;
  final GlobalKey<_ToastCardState> _hostKey = GlobalKey<_ToastCardState>();
  String? _lastMessage;
  DateTime? _lastShownAt;

  bool get isVisible => _entry != null;

  void show(
    BuildContext context, {
    required String message,
    required AppToastType type,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final DateTime now = DateTime.now();
    final bool duplicate =
        _lastMessage == message &&
        _lastShownAt != null &&
        now.difference(_lastShownAt!) < const Duration(seconds: 2);

    _lastMessage = message;
    _lastShownAt = now;

    if (_entry == null) {
      final OverlayState overlay = Overlay.of(context, rootOverlay: true);
      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (BuildContext overlayContext) => _ToastCard(
          key: _hostKey,
          initialMessage: message,
          initialType: type,
          initialActionLabel: actionLabel,
          initialOnAction: onAction,
          onGone: () {
            if (entry.mounted) entry.remove();
            if (identical(_entry, entry)) _entry = null;
          },
        ),
      );
      _entry = entry;
      overlay.insert(entry);
      return;
    }

    if (duplicate) {
      _hostKey.currentState?.restart();
      return;
    }

    _hostKey.currentState?.present(
      message: message,
      type: type,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  void dismiss() {
    final _ToastCardState? host = _hostKey.currentState;
    if (host != null) {
      host.dismiss();
      return;
    }
    final OverlayEntry? entry = _entry;
    _entry = null;
    if (entry != null && entry.mounted) entry.remove();
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({
    required this.initialMessage,
    required this.initialType,
    required this.initialActionLabel,
    required this.initialOnAction,
    required this.onGone,
    super.key,
  });

  final String initialMessage;
  final AppToastType initialType;
  final String? initialActionLabel;
  final VoidCallback? initialOnAction;
  final VoidCallback onGone;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.35),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  Timer? _timer;
  String _message = '';
  AppToastType _type = AppToastType.info;
  String? _actionLabel;
  VoidCallback? _onAction;
  double _dragOffset = 0;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _message = widget.initialMessage;
    _type = widget.initialType;
    _actionLabel = widget.initialActionLabel;
    _onAction = widget.initialOnAction;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.forward();
      _startTimer();
    });
  }

  void present({
    required String message,
    required AppToastType type,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _timer?.cancel();
    _message = message;
    _type = type;
    _actionLabel = actionLabel;
    _onAction = onAction;
    _dragOffset = 0;
    _leaving = false;
    _controller.value = 0;
    _controller.forward();
    _startTimer();
    if (mounted) setState(() {});
  }

  void restart() {
    _controller.forward();
    _startTimer();
  }

  void _startTimer() {
    if (_leaving) return;
    _timer?.cancel();
    final Duration duration = _actionLabel == null
        ? const Duration(milliseconds: 2500)
        : const Duration(seconds: 4);
    _timer = Timer(duration, dismiss);
  }

  Future<void> dismiss() async {
    if (_leaving) return;
    _leaving = true;
    _timer?.cancel();
    await _controller.reverse();
    widget.onGone();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _dragOffset += details.delta.dy;
  }

  void _onPanEnd(DragEndDetails details) {
    if (_dragOffset < -24 || details.velocity.pixelsPerSecond.dy < -300) {
      dismiss();
      return;
    }
    _dragOffset = 0;
    _startTimer();
  }

  void _onHorizontalEnd(DragEndDetails details) {
    if (details.velocity.pixelsPerSecond.dx.abs() > 350) {
      dismiss();
      return;
    }
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MediaQueryData media = MediaQuery.of(context);
    final (IconData icon, Color color) = switch (_type) {
      AppToastType.success => (
        PhosphorIconsRegular.checkCircle,
        AppColors.statusOngoing,
      ),
      AppToastType.info => (PhosphorIconsRegular.info, scheme.onSurfaceVariant),
      AppToastType.warning => (PhosphorIconsRegular.warning, AppColors.gold),
      AppToastType.error => (PhosphorIconsRegular.xCircle, scheme.error),
    };
    final double maxWidth = math.min(media.size.width * 0.9, 480);
    final double bottom =
        media.padding.bottom + AppSizes.navBarVisualHeight + AppSizes.lg;

    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      child: IgnorePointer(
        ignoring: _message.isEmpty,
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(
            opacity: _controller,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
                child: Listener(
                  onPointerDown: (_) => _timer?.cancel(),
                  onPointerUp: (_) => _startTimer(),
                  onPointerCancel: (_) => _startTimer(),
                  child: GestureDetector(
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    onHorizontalDragEnd: _onHorizontalEnd,
                    child: RepaintBoundary(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSizes.toastRadius,
                          ),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                            child: Material(
                              type: MaterialType.transparency,
                              child: Container(
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                  AppSizes.lg,
                                  AppSizes.md,
                                  AppSizes.md,
                                  AppSizes.md,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHigh.withValues(
                                    alpha: 0.94,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.toastRadius,
                                  ),
                                  border: Border.all(
                                    color: scheme.outlineVariant.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.25,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                // Explicit style: the toast lives in the root
                                // overlay, above the MaterialApp text defaults.
                                child: DefaultTextStyle(
                                  style: AppTextStyles.label.copyWith(
                                    fontSize: 13,
                                    color: scheme.onSurface,
                                    decoration: TextDecoration.none,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(icon, size: 18, color: color),
                                      const SizedBox(width: AppSizes.md),
                                      Flexible(
                                        child: Text(
                                          _message,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.label.copyWith(
                                            fontSize: 13,
                                            color: scheme.onSurface,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                      ),
                                      if (_actionLabel != null) ...<Widget>[
                                        const SizedBox(width: AppSizes.sm),
                                        TextButton(
                                          onPressed: () {
                                            final VoidCallback? action =
                                                _onAction;
                                            dismiss();
                                            action?.call();
                                          },
                                          style: TextButton.styleFrom(
                                            foregroundColor: scheme.primary,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSizes.sm,
                                            ),
                                            minimumSize: const Size(0, 32),
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          child: Text(
                                            _actionLabel!,
                                            style: AppTextStyles.label.copyWith(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: scheme.primary,
                                              decoration: TextDecoration.none,
                                            ),
                                          ),
                                        ),
                                      ],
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
      ),
    );
  }
}
