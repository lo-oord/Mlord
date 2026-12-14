import 'package:material_ui/material_ui.dart';

import 'settings_tile.dart';

class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.badge,
    this.enabled = true,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final bool value;
  final bool enabled;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : 0.45,
      child: SettingsTile(
        icon: icon,
        title: title,
        subtitle: subtitle,
        badge: badge,
        showChevron: false,
        onTap: enabled && onChanged != null
            ? () => onChanged!(!value)
            : null,
        trailing: Switch.adaptive(
          value: value,
          onChanged: enabled ? onChanged : null,
          activeTrackColor: scheme.primary,
        ),
      ),
    );
  }
}
