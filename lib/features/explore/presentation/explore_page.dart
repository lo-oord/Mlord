import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_empty_state.dart';

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: AppStrings.tabExplore,
      emptyStateIcon: PhosphorIconsRegular.compass,
      emptyStateDescription: AppStrings.exploreDescription,
    );
  }
}
