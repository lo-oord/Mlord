import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/manga.dart';
import '../../../../core/domain/source_ref.dart';
import '../../../../core/widgets/manga_list_tile.dart';
import '../../../latest/application/manga_meta_providers.dart';
import '../../../latest/domain/manga_meta.dart';

/// Search result card that fills the facts the search page does not print.
class MangaResultTile extends ConsumerWidget {
  const MangaResultTile({required this.manga, required this.onTap, super.key});

  final Manga manga;
  final VoidCallback onTap;

  Manga _merged(Manga manga, MangaMeta? meta) {
    if (meta == null) return manga;
    return manga.copyWith(
      genres: manga.genres.isEmpty ? meta.genres : null,
      status: manga.status ?? meta.status,
      rating: manga.rating == 0 ? meta.rating : null,
      releaseYear: manga.releaseYear ?? meta.releaseYear,
      chapterCount: manga.chapterCount == 0 ? meta.chapterCount : null,
      latestChapter: manga.latestChapter == 0 ? meta.latestChapter : null,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MangaMeta? meta = ref.watch(mangaMetaProvider(mangaKey(manga.sourceId, manga.id))).value;
    return MangaListTile(manga: _merged(manga, meta), onTap: onTap);
  }
}
