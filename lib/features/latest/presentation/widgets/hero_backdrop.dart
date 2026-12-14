import 'package:material_ui/material_ui.dart';

/// Soft gradient built from the current cover color.
class HeroBackdrop extends StatelessWidget {
  const HeroBackdrop({required this.color, super.key});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color target = color ?? scheme.primary;

    return IgnorePointer(
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: target),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeOut,
        builder: (BuildContext context, Color? animated, Widget? child) {
          final Color base = animated ?? target;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  base.withValues(alpha: 0.55),
                  base.withValues(alpha: 0.22),
                  scheme.surfaceContainerLowest.withValues(alpha: 0.0),
                ],
                stops: const <double>[0, 0.45, 1],
              ),
            ),
          );
        },
      ),
    );
  }
}
