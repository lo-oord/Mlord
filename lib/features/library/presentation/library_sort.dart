import '../../../core/l10n/l10n.dart';

enum LibrarySort { added, title, rating, lastRead }

extension LibrarySortLabel on LibrarySort {
  String label(AppLocalizations l10n) => switch (this) {
        LibrarySort.added => l10n.sortAdded,
        LibrarySort.title => l10n.sortTitle,
        LibrarySort.rating => l10n.sortRating,
        LibrarySort.lastRead => l10n.sortLastRead,
      };
}
