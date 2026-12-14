import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_empty_state.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: AppStrings.tabSettings,
      emptyStateIcon: PhosphorIconsRegular.gearSix,
      emptyStateDescription: AppStrings.settingsDescription,
    );
  }
}
