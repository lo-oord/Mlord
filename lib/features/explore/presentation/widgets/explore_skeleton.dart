import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/manga_list_skeleton.dart';

/// Explore placeholder: the same tiles as the loaded list, same side, same
/// heights, inside the same horizontal padding.
class ExploreSkeleton extends StatelessWidget {
  const ExploreSkeleton({this.count = 6, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.pageHorizontalPadding,
              0,
              AppSizes.pageHorizontalPadding,
              AppSizes.xs,
            ),
            child: _LabelBone(),
          ),
          MangaListSkeleton(count: count),
        ],
      ),
    );
  }
}

class _LabelBone extends StatelessWidget {
  const _LabelBone();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      width: 84,
      height: 13,
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
