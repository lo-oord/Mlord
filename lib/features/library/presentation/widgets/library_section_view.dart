import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/domain/source_ref.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../../core/widgets/manga_list_tile.dart';
import '../../../latest/application/latest_providers.dart';
import '../../application/library_providers.dart';
import '../../application/reading_providers.dart';
import '../../domain/library_section.dart';
import '../library_actions.dart';
import '../library_section_labels.dart';
import '../library_sort.dart';
import 'library_section_skeleton.dart';

class LibrarySectionView extends ConsumerStatefulWidget {
  const LibrarySectionView({
    required this.section,
    required this.query,
    required this.sort,
    super.key,
  });

  final LibrarySection section;
  final String query;
  final LibrarySort sort;

  @override
  ConsumerState<LibrarySectionView> createState() => _LibrarySectionViewState();
}

class _LibrarySectionViewState extends ConsumerState<LibrarySectionView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AsyncValue<LatestState> catalogue = ref.watch(latestMangaProvider);
    final List<Manga> all =
        ref.watch(librarySectionsProvider)[widget.section] ?? const <Manga>[];
    final String query = widget.query.trim().toLowerCase();

    // The saved entries need the catalogue to render their tiles.
    if (catalogue.isLoading &&
        !catalogue.hasValue &&
        ref.watch(libraryProvider).isNotEmpty) {
      return const LibrarySectionSkeleton();
    }

    final List<Manga> items = all
        .where(
          (Manga manga) =>
              query.isEmpty || manga.title.toLowerCase().contains(query),
        )
        .toList();

    final Map<String, double?> lastReads = <String, double?>{
      for (final Manga manga in items)
        manga.id: ref.watch(
          lastReadChapterProvider(mangaKey(manga.sourceId, manga.id)),
        ),
    };

    switch (widget.sort) {
      case LibrarySort.added:
        break;
      case LibrarySort.title:
        items.sort((Manga a, Manga b) => a.title.compareTo(b.title));
      case LibrarySort.rating:
        items.sort((Manga a, Manga b) => b.rating.compareTo(a.rating));
      case LibrarySort.lastRead:
        items.sort(
          (Manga a, Manga b) =>
              (lastReads[b.id] ?? -1).compareTo(lastReads[a.id] ?? -1),
        );
    }

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.pageBottomInset),
          child: AppStateView(
            icon: widget.section.icon,
            title: widget.section.emptyTitle(context.l10n),
            description: widget.section.emptyDescription(context.l10n),
          ),
        ),
      );
    }

    final String signature = items
        .map((Manga m) => mangaKey(m.sourceId, m.id))
        .join(',');

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: ListView.separated(
        key: PageStorageKey<String>(
          'library-${widget.section.name}-$signature',
        ),
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSizes.pageHorizontalPadding,
          AppSizes.sm,
          AppSizes.pageHorizontalPadding,
          AppSizes.pageBottomInset + AppSizes.lg,
        ),
        itemCount: items.length,
        separatorBuilder: (BuildContext context, int index) => Divider(
          height: 1,
          thickness: 1,
          color: scheme.outlineVariant.withValues(alpha: 0.22),
        ),
        itemBuilder: (BuildContext context, int index) {
          final Manga manga = items[index];
          final double? lastRead = lastReads[manga.id];
          final bool showProgress =
              widget.section == LibrarySection.reading && lastRead != null;

          return MangaListTile(
                manga: manga,
                enableHero: false,
                showLibraryBadge: false,
                lastReadChapter: lastRead,
                progress: showProgress
                    ? (lastRead / manga.latestChapter).clamp(0, 1).toDouble()
                    : null,
                onTap: () => context.push(
                  AppRoutes.mangaDetail(manga.id, source: manga.sourceId),
                ),
                onLongPress: (Rect anchor) => showLibraryMangaActions(
                  context: context,
                  ref: ref,
                  manga: manga,
                  section: widget.section,
                  anchor: anchor,
                ),
              )
              .animate(delay: (index.clamp(0, 8) * 40).ms)
              .fadeIn(duration: 280.ms, curve: Curves.easeOut);
        },
      ),
    );
  }
}
