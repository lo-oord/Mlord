import 'package:material_ui/material_ui.dart';

/// Small translucent circle used over images and in action rows.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.dark = false,
    this.size = 52,
    super.key,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String semanticLabel;
  final bool dark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color background = dark
        ? Colors.black.withValues(alpha: 0.38)
        : scheme.onSurface.withValues(alpha: 0.08);
    final Color foreground = dark ? Colors.white : scheme.onSurface;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 20, color: foreground),
          ),
        ),
      ),
    );
  }
}
