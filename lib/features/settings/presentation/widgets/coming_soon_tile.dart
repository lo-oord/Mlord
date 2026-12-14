import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/snackbars.dart';
import 'settings_badge.dart';
import 'settings_tile.dart';

class ComingSoonTile extends StatelessWidget {
  const ComingSoonTile({
    required this.icon,
    required this.title,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return SettingsTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      badge: SettingsBadge(text: context.l10n.comingSoon),
      onTap: () => showComingSoonSnackBar(context),
    );
  }
}
