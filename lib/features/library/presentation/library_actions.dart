import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';

import '../../../core/domain/manga.dart';
import '../../../core/domain/source_ref.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/share_actions.dart';
import '../../../core/utils/snackbars.dart';
import '../../../core/widgets/app_popup_menu.dart';
import '../../account/application/account_providers.dart';
import '../../account/presentation/widgets/guest_library_prompt.dart';
import '../application/library_providers.dart';
import '../application/reading_providers.dart';
import '../domain/library_section.dart';
import 'library_section_labels.dart';

IconData _sectionIcon(LibrarySection section) => section.icon;

List<AppPopupAction> _sectionActions({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
  LibrarySection? exclude,
}) {
  return <AppPopupAction>[
    for (final LibrarySection section in LibrarySection.values)
      if (section != exclude)
        AppPopupAction(
          label: section.label(context.l10n),
          icon: _sectionIcon(section),
          onSelected: () => addMangaToLibrary(
            context: context,
            ref: ref,
            manga: manga,
            section: section,
          ),
        ),
  ];
}

/// Adds the manga and shows a short confirmation.
void addMangaToLibrary({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
  required LibrarySection section,
}) {
  if (!ref.read(canUseLibraryProvider)) {
    showGuestLibraryPrompt(context);
    return;
  }
  ref
      .read(libraryProvider.notifier)
      .addTo(manga.id, section, sourceId: manga.sourceId, snapshot: manga);
  showMessageSnackBar(
    context,
    context.l10n.libraryAddedTo(section.label(context.l10n)),
  );
}

/// Removes the manga and offers an undo action.
void removeMangaFromLibrary({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
}) {
  final String key = mangaKey(manga.sourceId, manga.id);
  final LibrarySection? section = ref.read(libraryProvider)[key]?.section;
  ref.read(libraryProvider.notifier).remove(key);
  showUndoSnackBar(
    context,
    message: context.l10n.libraryRemoved,
    onUndo: () {
      if (section != null) {
        ref
            .read(libraryProvider.notifier)
            .addTo(
              manga.id,
              section,
              sourceId: manga.sourceId,
              snapshot: manga,
            );
      }
    },
  );
}

/// Opens the four section choices in a floating menu anchored to the button.
Future<void> showLibrarySectionMenu({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
  required Rect anchor,
}) {
  return showAppPopupMenu(
    context: context,
    anchor: anchor,
    title: context.l10n.menuAddToLibrary,
    actions: _sectionActions(context: context, ref: ref, manga: manga),
  );
}

void _openDetails(BuildContext context, Manga manga) {
  context.push(
    AppRoutes.mangaDetail(manga.id, source: manga.sourceId),
  );
}

void _openReader(
  BuildContext context,
  WidgetRef ref,
  Manga manga,
  double chapter,
) {
  ref
      .read(readChaptersProvider.notifier)
      .markRead(manga.id, chapter, sourceId: manga.sourceId);
  context.push(
    AppRoutes.reader(manga.id, chapter, source: manga.sourceId),
  );
}

Future<void> showLatestMangaActions({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
  required Rect anchor,
}) async {
  if (!ref.read(canUseLibraryProvider)) {
    await showGuestLibraryPrompt(context);
    return;
  }
  final bool saved = ref
      .read(libraryProvider)
      .containsKey(mangaKey(manga.sourceId, manga.id));

  final List<AppPopupAction> actions = <AppPopupAction>[
    if (saved)
      AppPopupAction(
        label: context.l10n.menuRemoveFromLibrary,
        icon: PhosphorIconsRegular.bookmarkSimple,
        danger: true,
        onSelected: () => removeMangaFromLibrary(
          context: context,
          ref: ref,
          manga: manga,
        ),
      )
    else
      AppPopupAction(
        label: context.l10n.menuAddToLibrary,
        icon: PhosphorIconsRegular.plus,
        children: _sectionActions(
          context: context,
          ref: ref,
          manga: manga,
        ),
      ),
    AppPopupAction(
      label: context.l10n.menuOpenDetails,
      icon: PhosphorIconsRegular.info,
      onSelected: () => _openDetails(context, manga),
    ),
    AppPopupAction(
      label: context.l10n.menuReadLastChapter,
      icon: PhosphorIconsRegular.bookOpen,
      onSelected: () => _openReader(context, ref, manga, manga.latestChapter),
    ),
    AppPopupAction(
      label: context.l10n.menuShare,
      icon: PhosphorIconsRegular.shareNetwork,
      onSelected: () => shareWork(context, title: manga.title),
    ),
  ];

  await showAppPopupMenu(context: context, anchor: anchor, actions: actions);
}

Future<void> showLibraryMangaActions({
  required BuildContext context,
  required WidgetRef ref,
  required Manga manga,
  required LibrarySection section,
  required Rect anchor,
}) async {
  if (!ref.read(canUseLibraryProvider)) {
    await showGuestLibraryPrompt(context);
    return;
  }
  final String workKey = mangaKey(manga.sourceId, manga.id);
  final Set<double> read = ref.read(readChaptersForProvider(workKey));
  final double? lastRead = read.isEmpty
      ? null
      : read.reduce((double a, double b) => a > b ? a : b);

  final List<AppPopupAction> actions = <AppPopupAction>[
    AppPopupAction(
      label: context.l10n.menuMoveTo,
      icon: PhosphorIconsRegular.arrowsLeftRight,
      children: <AppPopupAction>[
        for (final LibrarySection target in LibrarySection.values)
          if (target != section)
            AppPopupAction(
              label: target.label(context.l10n),
              icon: target.icon,
              onSelected: () {
                ref.read(libraryProvider.notifier).moveTo(workKey, target);
              },
            ),
      ],
    ),
    if (section == LibrarySection.reading) ...<AppPopupAction>[
      AppPopupAction(
        label: context.l10n.menuContinueReading,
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
        label: context.l10n.menuMarkCompleted,
        icon: PhosphorIconsRegular.checkCircle,
        onSelected: () {
          ref
              .read(readChaptersProvider.notifier)
              .markRead(
              manga.id,
              manga.latestChapter,
              sourceId: manga.sourceId,
            );
          ref
              .read(libraryProvider.notifier)
              .moveTo(workKey, LibrarySection.completed);
        },
      ),
    ],
    if (section == LibrarySection.completed)
      AppPopupAction(
        label: context.l10n.menuReread,
        icon: PhosphorIconsRegular.arrowCounterClockwise,
        onSelected: () {
          ref.read(readChaptersProvider.notifier).clear(workKey);
          ref
              .read(libraryProvider.notifier)
              .moveTo(workKey, LibrarySection.reading);
        },
      ),
    if (section == LibrarySection.later || section == LibrarySection.planned)
      AppPopupAction(
        label: context.l10n.menuStartReading,
        icon: PhosphorIconsRegular.bookOpen,
        onSelected: () => _openReader(context, ref, manga, 1),
      ),
    AppPopupAction(
      label: context.l10n.menuOpenDetails,
      icon: PhosphorIconsRegular.info,
      onSelected: () => _openDetails(context, manga),
    ),
    AppPopupAction(
      label: context.l10n.menuRemoveFromLibrary,
      icon: PhosphorIconsRegular.trashSimple,
      danger: true,
      onSelected: () =>
          removeMangaFromLibrary(context: context, ref: ref, manga: manga),
    ),
  ];

  await showAppPopupMenu(context: context, anchor: anchor, actions: actions);
}
