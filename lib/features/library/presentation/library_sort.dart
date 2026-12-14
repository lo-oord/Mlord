import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';

enum LibrarySort { added, title, rating, lastRead }

extension LibrarySortLabel on LibrarySort {
  String label(AppLocalizations l10n) => switch (this) {
    LibrarySort.added => l10n.sortAdded,
    LibrarySort.title => l10n.sortTitle,
    LibrarySort.rating => l10n.sortRating,
    LibrarySort.lastRead => l10n.sortLastRead,
  };

  IconData get icon => switch (this) {
    LibrarySort.added => PhosphorIconsRegular.clockCounterClockwise,
    LibrarySort.title => PhosphorIconsRegular.textAa,
    LibrarySort.rating => PhosphorIconsRegular.star,
    LibrarySort.lastRead => PhosphorIconsRegular.bookOpen,
  };
}
