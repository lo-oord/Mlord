import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_empty_state.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: AppStrings.tabLibrary,
      emptyStateIcon: PhosphorIconsRegular.books,
      emptyStateDescription: AppStrings.libraryDescription,
    );
  }
}
