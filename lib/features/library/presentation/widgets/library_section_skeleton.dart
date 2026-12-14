import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/manga_list_skeleton.dart';

/// Library tab placeholder while the catalogue is still loading.
class LibrarySectionSkeleton extends StatelessWidget {
  const LibrarySectionSkeleton({this.count = 4, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(
        top: AppSizes.sm,
        bottom: AppSizes.pageBottomInset + AppSizes.lg,
      ),
      child: MangaListSkeleton(count: count),
    );
  }
}
