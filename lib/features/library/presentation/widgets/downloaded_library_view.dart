import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/domain/source_ref.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/size_format.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../../core/widgets/manga_list_tile.dart';
import '../../../downloads/application/downloads_providers.dart';
import '../../../downloads/domain/download_models.dart';

/// The "saved" tab of the library: works read from this device.
class DownloadedLibraryView extends ConsumerWidget {
  const DownloadedLibraryView({
    required this.query,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final String query;

  /// Composite `sourceId|mangaId` keys selected for deletion.
  final Set<String> selected;
  final void Function(DownloadedManga manga) onTap;
  final void Function(DownloadedManga manga) onLongPress;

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

    final bool selecting = selected.isNotEmpty;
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
          selecting: selecting,
          selected: selected.contains(manga.mangaId),
          onTap: () => onTap(manga),
          onLongPress: () => onLongPress(manga),
        );
      },
    );
  }
}

class _SavedTile extends ConsumerWidget {
  const _SavedTile({
    required this.manga,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final DownloadedManga manga;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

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
      chapterCount: manga.chapterCount,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected
            ? scheme.primary.withValues(alpha: 0.09)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSizes.tileRadius),
        border: Border.all(
          color: selected
              ? scheme.primary.withValues(alpha: 0.45)
              : Colors.transparent,
        ),
      ),
      child: Stack(
        children: <Widget>[
          MangaListTile(
            manga: model,
            enableHero: false,
            showLibraryBadge: false,
            onTap: onTap,
            onLongPress: (Rect _) async => onLongPress(),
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
          ),
          if (selecting)
            PositionedDirectional(
              top: AppSizes.sm,
              end: AppSizes.sm,
              child: _SavedCheck(selected: selected),
            ),
        ],
      ),
    );
  }
}

class _SavedCheck extends StatelessWidget {
  const _SavedCheck({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected
            ? scheme.primary
            : scheme.surfaceContainerHigh.withValues(alpha: 0.9),
        border: selected
            ? null
            : Border.all(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                width: 1.5,
              ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Icon(
          PhosphorIconsRegular.check,
          size: 14,
          color: scheme.onPrimary,
        ),
      ),
    );
  }
}
