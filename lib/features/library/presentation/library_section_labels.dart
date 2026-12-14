import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';
import '../domain/library_section.dart';

extension LibrarySectionPresentation on LibrarySection {
  String label(AppLocalizations l10n) => switch (this) {
        LibrarySection.reading => l10n.librarySectionReading,
        LibrarySection.later => l10n.librarySectionLater,
        LibrarySection.completed => l10n.librarySectionCompleted,
        LibrarySection.planned => l10n.librarySectionPlanned,
      };

  String emptyTitle(AppLocalizations l10n) => switch (this) {
        LibrarySection.reading => l10n.libraryEmptyTitleReading,
        LibrarySection.later => l10n.libraryEmptyTitleLater,
        LibrarySection.completed => l10n.libraryEmptyTitleCompleted,
        LibrarySection.planned => l10n.libraryEmptyTitlePlanned,
      };

  String emptyDescription(AppLocalizations l10n) => switch (this) {
        LibrarySection.reading => l10n.libraryEmptyDescriptionReading,
        LibrarySection.later => l10n.libraryEmptyDescriptionLater,
        LibrarySection.completed => l10n.libraryEmptyDescriptionCompleted,
        LibrarySection.planned => l10n.libraryEmptyDescriptionPlanned,
      };

  IconData get icon => switch (this) {
        LibrarySection.reading => PhosphorIconsRegular.bookOpen,
        LibrarySection.later => PhosphorIconsRegular.clock,
        LibrarySection.completed => PhosphorIconsRegular.checkCircle,
        LibrarySection.planned => PhosphorIconsRegular.bookmarks,
      };
}
