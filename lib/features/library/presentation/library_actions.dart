import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/domain/manga.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/snackbars.dart';
import '../../../core/widgets/app_popup_menu.dart';
import '../application/library_providers.dart';
import '../application/reading_providers.dart';
import '../domain/library_section.dart';
import 'library_section_labels.dart';

IconData _sectionIcon(LibrarySection section) => section.icon;

List<AppPopupAction> _sectionActions({
  required BuildContext context,
  required WidgetRef ref,
  required String mangaId,
  LibrarySection? exclude,
}) {
  return <AppPopupAction>[
    for (final LibrarySection section in LibrarySection.values)
      if (section != exclude)
        AppPopupAction(
          label: section.label,
          icon: _sectionIcon(section),
          onSelected: () => addMangaToLibrary(
            context: context,
            ref: ref,
            mangaId: mangaId,
            section: section,
          ),
        ),
  ];
}

/// Adds the manga and shows a short confirmation.
void addMangaToLibrary({
  required BuildContext context,
  required WidgetRef ref,
  required String mangaId,
  required LibrarySection section,
}) {
  ref.read(libraryProvider.notifier).addTo(mangaId, section);
  showMessageSnackBar(context, AppStrings.libraryAddedTo(section.label));
}

/// Removes the manga and offers an undo action.
void removeMangaFromLibrary({
  required BuildContext context,
  required WidgetRef ref,
  required String mangaId,
}) {
  final LibrarySection? section = ref
      .read(libraryProvider)
      .containsKey(mangaId)
      ? ref.read(libraryProvider)[mangaId]?.section
      : null;
  ref.read(libraryProvider.notifier).remove(mangaId);
  showUndoSnackBar(
    context,
    message: AppStrings.libraryRemoved,
    onUndo: () {
      if (section != null) {
        ref.read(libraryProvider.notifier).addTo(mangaId, section);
      }
    },
  );
}

/// Opens the four section choices in a floating menu anchored to the button.
Future<void> showLibrarySectionMenu({
  required BuildContext context,
  required WidgetRef ref,
  required String mangaId,
  required Rect anchor,
}) {
  return showAppPopupMenu(
    context: context,
    anchor: anchor,
    title: AppStrings.menuAddToLibrary,
    actions: _sectionActions(context: context, ref: ref, mangaId: mangaId),
  );
}

void _openDetails(BuildContext context, Manga manga) {
  context.push(AppRoutes.mangaDetail(manga.id));
}

void _openReader(
  BuildContext context,
  WidgetRef ref,
  Manga manga,
  int chapter,
) {
  ref.read(readChaptersProvider.notifier).markRead(manga.id, chapter);
  context.push(AppRoutes.reader(manga.id, chapter));
}

Future<void> showLatestMangaActions({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
  required Rect anchor,
}) async {
  final bool saved = ref.read(libraryProvider).containsKey(manga.id);

  final List<AppPopupAction> actions = <AppPopupAction>[
    if (saved)
      AppPopupAction(
        label: AppStrings.menuRemoveFromLibrary,
        icon: PhosphorIconsRegular.bookmarkSimple,
        danger: true,
        onSelected: () => removeMangaFromLibrary(
          context: context,
          ref: ref,
          mangaId: manga.id,
        ),
      )
    else
      AppPopupAction(
        label: AppStrings.menuAddToLibrary,
        icon: PhosphorIconsRegular.plus,
        children: _sectionActions(
          context: context,
          ref: ref,
          mangaId: manga.id,
        ),
      ),
    AppPopupAction(
      label: AppStrings.menuOpenDetails,
      icon: PhosphorIconsRegular.info,
      onSelected: () => _openDetails(context, manga),
    ),
    AppPopupAction(
      label: AppStrings.menuReadLastChapter,
      icon: PhosphorIconsRegular.bookOpen,
      onSelected: () => _openReader(context, ref, manga, manga.latestChapter),
    ),
    AppPopupAction(
      label: AppStrings.menuShare,
      icon: PhosphorIconsRegular.shareNetwork,
      onSelected: () => showComingSoonSnackBar(context),
    ),
  ];

  await showAppPopupMenu(
    context: context,
    anchor: anchor,
    actions: actions,
  );
}

Future<void> showLibraryMangaActions({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
  required LibrarySection section,
  required Rect anchor,
}) async {
  final Set<int> read = ref.read(readChaptersForProvider(manga.id));
  final int? lastRead =
      read.isEmpty ? null : read.reduce((int a, int b) => a > b ? a : b);

  final List<AppPopupAction> actions = <AppPopupAction>[
    AppPopupAction(
      label: AppStrings.menuMoveTo,
      icon: PhosphorIconsRegular.arrowsLeftRight,
      children: <AppPopupAction>[
        for (final LibrarySection target in LibrarySection.values)
          if (target != section)
            AppPopupAction(
              label: target.label,
              icon: target.icon,
              onSelected: () {
                ref.read(libraryProvider.notifier).moveTo(manga.id, target);
              },
            ),
      ],
    ),
    if (section == LibrarySection.reading) ...<AppPopupAction>[
      AppPopupAction(
        label: AppStrings.menuContinueReading,
        icon: PhosphorIconsRegular.bookOpen,
        onSelected: () => _openReader(
          context,
          ref,
          manga,
          (lastRead ?? 0) + 1 > manga.latestChapter
              ? manga.latestChapter
              : (lastRead ?? 0) + 1,
        ),
      ),
      AppPopupAction(
        label: AppStrings.menuMarkCompleted,
        icon: PhosphorIconsRegular.checkCircle,
        onSelected: () {
          ref
              .read(readChaptersProvider.notifier)
              .markRead(manga.id, manga.latestChapter);
          ref
              .read(libraryProvider.notifier)
              .moveTo(manga.id, LibrarySection.completed);
        },
      ),
    ],
    if (section == LibrarySection.completed)
      AppPopupAction(
        label: AppStrings.menuReread,
        icon: PhosphorIconsRegular.arrowCounterClockwise,
        onSelected: () {
          ref.read(readChaptersProvider.notifier).clear(manga.id);
          ref
              .read(libraryProvider.notifier)
              .moveTo(manga.id, LibrarySection.reading);
        },
      ),
    if (section == LibrarySection.later ||
        section == LibrarySection.planned)
      AppPopupAction(
        label: AppStrings.menuStartReading,
        icon: PhosphorIconsRegular.bookOpen,
        onSelected: () => _openReader(context, ref, manga, 1),
      ),
    AppPopupAction(
      label: AppStrings.menuOpenDetails,
      icon: PhosphorIconsRegular.info,
      onSelected: () => _openDetails(context, manga),
    ),
    AppPopupAction(
      label: AppStrings.menuRemoveFromLibrary,
      icon: PhosphorIconsRegular.trashSimple,
      danger: true,
      onSelected: () => removeMangaFromLibrary(
        context: context,
        ref: ref,
        mangaId: manga.id,
      ),
    ),
  ];

  await showAppPopupMenu(
    context: context,
    anchor: anchor,
    actions: actions,
  );
}
