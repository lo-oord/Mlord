import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_haptics.dart';

class NavDestinationData {
  const NavDestinationData({
    required this.label,
    required this.path,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
}

/// Hand-built floating navigation bar with blur, a sliding highlight
/// and an expanding label for the active destination.
class FloatingBottomNavBar extends StatelessWidget {
  const FloatingBottomNavBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.onDestinationLongPress,
    super.key,
  });

  final List<NavDestinationData> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final ValueChanged<int>? onDestinationLongPress;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final BorderRadius radius = BorderRadius.circular(AppSizes.radiusXXl);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(
        left: AppSizes.navBarSideMargin,
        right: AppSizes.navBarSideMargin,
        bottom: AppSizes.navBarBottomMargin,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(
                alpha: scheme.brightness == Brightness.dark ? 0.45 : 0.12,
              ),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppSizes.blurSigma,
              sigmaY: AppSizes.blurSigma,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSizes.navBarPadding),
              decoration: BoxDecoration(
                borderRadius: radius,
                color: scheme.surface.withValues(alpha: 0.82),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  for (int index = 0; index < destinations.length; index++)
                    _NavItem(
                      data: destinations[index],
                      isSelected: index == selectedIndex,
                      onTap: () {
                        if (index == selectedIndex) return;
                        AppHaptics.tap();
                        onDestinationSelected(index);
                      },
                      onLongPress: onDestinationLongPress == null
                          ? null
                          : () => onDestinationLongPress!(index),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.data,
    required this.isSelected,
    required this.onTap,
    this.onLongPress,
  });

  final NavDestinationData data;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color selectedColor = scheme.primary;
    final Color idleColor = scheme.onSurfaceVariant.withValues(alpha: 0.7);

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.data.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: widget.isSelected
                  ? AppSizes.lg
                  : AppSizes.navBarItemPadding,
              vertical: AppSizes.navBarItemPadding,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              color: widget.isSelected
                  ? selectedColor.withValues(alpha: 0.14)
                  : Colors.transparent,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  widget.isSelected
                      ? widget.data.selectedIcon
                      : widget.data.icon,
                  size: 24,
                  color: widget.isSelected ? selectedColor : idleColor,
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  alignment: AlignmentDirectional.centerStart,
                  child: widget.isSelected
                      ? Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSizes.sm,
                          ),
                          child: Text(
                            widget.data.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              color: selectedColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
