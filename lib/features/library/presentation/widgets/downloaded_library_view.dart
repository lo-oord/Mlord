import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/domain/source_ref.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/size_format.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../../core/widgets/manga_list_tile.dart';
import '../../../downloads/application/downloads_providers.dart';
import '../../../downloads/domain/download_models.dart';

/// The "saved" tab of the library: works read from this device.
class DownloadedLibraryView extends ConsumerWidget {
  const DownloadedLibraryView({required this.query, super.key});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final String needle = query.trim().toLowerCase();
    final List<DownloadedManga> all = ref.watch(downloadedMangasProvider);
    final List<DownloadedManga> items = needle.isEmpty
        ? all
        : all
              .where(
                (DownloadedManga manga) =>
                    manga.title.toLowerCase().contains(needle),
              )
              .toList(growable: false);

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xxl),
          child: AppStateView(
            icon: PhosphorIconsRegular.downloadSimple,
            title: l10n.downloadsLibraryEmptyTitle,
            description: l10n.downloadsLibraryEmptyDescription,
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pageHorizontalPadding,
        0,
        AppSizes.pageHorizontalPadding,
        AppSizes.pageBottomInset,
      ),
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final DownloadedManga manga = items[index];
        return _SavedTile(
          key: ValueKey<String>(manga.mangaId),
          manga: manga,
          onTap: () {
            final MangaRef ref = MangaRef.fromKey(manga.mangaId);
            context.push(
              AppRoutes.mangaDetail(ref.mangaId, source: ref.sourceId) +
                  (ref.sourceId.isEmpty ? '?downloaded=1' : '&downloaded=1'),
            );
          },
        );
      },
    );
  }
}

class _SavedTile extends ConsumerWidget {
  const _SavedTile({required this.manga, required this.onTap, super.key});

  final DownloadedManga manga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final MangaRef work = MangaRef.fromKey(manga.mangaId);
    final details = ref.watch(downloadedDetailsProvider(manga.mangaId)).value;
    final stored = ref.watch(storedMangaProvider(manga.mangaId)).value;

    final Manga model = Manga(
      id: work.mangaId,
      sourceId: work.sourceId,
      title: details?.title ?? manga.title,
      coverUrl: manga.coverPath,
      genres: details?.genres ?? stored?.genres ?? const <String>[],
      latestChapter: details?.chapters.isEmpty ?? true
          ? 0
          : details!.chapters.last.number,
      updatedAt: manga.updatedAt,
      isNew: false,
      description: details?.description ?? '',
      releaseYear: details?.releaseYear ?? stored?.releaseYear,
      rating: details?.rating ?? stored?.rating ?? 0,
      status: details?.status ?? stored?.status,
      chapterCount: stored?.chapters.length ?? 0,
    );

    return MangaListTile(
      manga: model,
      enableHero: false,
      showLibraryBadge: false,
      onTap: onTap,
      badge: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.sm,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              PhosphorIconsRegular.downloadSimple,
              size: 12,
              color: scheme.primary,
            ),
            const SizedBox(width: AppSizes.xs),
            Text(
              l10n.downloadsBadge(
                '${manga.chapterCount}',
                formatBytes(context, manga.bytes),
              ),
              style: AppTextStyles.label.copyWith(
                fontSize: 11,
                color: scheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
