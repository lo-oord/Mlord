import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_strings.dart';
import '../domain/library_section.dart';

extension LibrarySectionPresentation on LibrarySection {
  String get label => switch (this) {
        LibrarySection.reading => AppStrings.librarySectionReading,
        LibrarySection.later => AppStrings.librarySectionLater,
        LibrarySection.completed => AppStrings.librarySectionCompleted,
        LibrarySection.planned => AppStrings.librarySectionPlanned,
      };

  String get emptyTitle => switch (this) {
        LibrarySection.reading => AppStrings.libraryEmptyTitleReading,
        LibrarySection.later => AppStrings.libraryEmptyTitleLater,
        LibrarySection.completed => AppStrings.libraryEmptyTitleCompleted,
        LibrarySection.planned => AppStrings.libraryEmptyTitlePlanned,
      };

  String get emptyDescription => switch (this) {
        LibrarySection.reading => AppStrings.libraryEmptyDescriptionReading,
        LibrarySection.later => AppStrings.libraryEmptyDescriptionLater,
        LibrarySection.completed => AppStrings.libraryEmptyDescriptionCompleted,
        LibrarySection.planned => AppStrings.libraryEmptyDescriptionPlanned,
      };

  IconData get icon => switch (this) {
        LibrarySection.reading => PhosphorIconsRegular.bookOpen,
        LibrarySection.later => PhosphorIconsRegular.clock,
        LibrarySection.completed => PhosphorIconsRegular.checkCircle,
        LibrarySection.planned => PhosphorIconsRegular.bookmarks,
      };
}
