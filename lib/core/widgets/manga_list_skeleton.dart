import 'package:material_ui/material_ui.dart';

import '../constants/app_sizes.dart';
import '../domain/manga.dart';
import '../domain/manga_status.dart';
import 'app_skeleton.dart';
import 'manga_list_tile.dart';

/// Loading list built from the real [MangaListTile].
///
/// Because it uses the same widget, the cover sits on the same side as the
/// loaded tile in both RTL and LTR, and every line has the real height.
class MangaListSkeleton extends StatelessWidget {
  const MangaListSkeleton({this.count = 6, super.key});

  final int count;

  static Manga _manga() => Manga(
    id: 'skeleton-manga',
    title: 'Loading manga title',
    coverUrl: '',
    genres: const <String>['Loading genre'],
    latestChapter: 12,
    updatedAt: DateTime.now(),
    isNew: false,
    description: '',
    releaseYear: 2024,
    rating: 8,
    status: MangaStatus.ongoing,
  );

  static void _ignore() {}

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Manga manga = _manga();

    return AppSkeleton(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pageHorizontalPadding,
        ),
        child: Column(
          children: <Widget>[
            for (int index = 0; index < count; index++) ...<Widget>[
              MangaListTile(
                key: ValueKey<String>('skeleton-tile-$index'),
                manga: manga,
                skeleton: true,
                enableHero: false,
                onTap: _ignore,
              ),
              if (index != count - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.22),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
