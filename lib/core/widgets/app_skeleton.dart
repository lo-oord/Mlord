import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Shimmer colours taken from the active theme (dark, AMOLED or light).
ShimmerEffect appSkeletonEffect(BuildContext context) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  final double strength = scheme.brightness == Brightness.dark ? 0.10 : 0.06;

  return ShimmerEffect(
    baseColor: Color.alphaBlend(
      scheme.onSurface.withValues(alpha: strength),
      scheme.surfaceContainerLow,
    ),
    highlightColor: Color.alphaBlend(
      scheme.onSurface.withValues(alpha: strength * 2.1),
      scheme.surfaceContainerHigh,
    ),
    duration: const Duration(milliseconds: 1100),
  );
}

/// Skeleton built from the same widgets as the real content.
///
/// One [Skeletonizer] owns one animation controller, so every bone on the
/// screen shares a single shimmer. It ignores pointers, stops the animation
/// as soon as [enabled] is false, and its ticker stops with [TickerMode] when
/// the screen is not visible.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: enabled,
      ignorePointers: true,
      effect: appSkeletonEffect(context),
      child: child,
    );
  }
}

/// Short fade between a skeleton and the real content.
class SkeletonFade extends StatelessWidget {
  const SkeletonFade({required this.child, super.key});

  final Widget child;

  static const Duration _duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _duration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: child,
    );
  }
}

/// Turns a loading state into an error state after [duration].
///
/// The timer starts when the widget mounts and is cancelled on dispose, so
/// the user never stays on a skeleton forever.
class LoadingTimeout extends StatefulWidget {
  const LoadingTimeout({
    required this.child,
    required this.onTimeout,
    this.duration = const Duration(seconds: 15),
    super.key,
  });

  final Widget child;
  final VoidCallback onTimeout;
  final Duration duration;

  @override
  State<LoadingTimeout> createState() => _LoadingTimeoutState();
}

class _LoadingTimeoutState extends State<LoadingTimeout> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, () {
      if (mounted) widget.onTimeout();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
