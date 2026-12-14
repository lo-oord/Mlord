import '../../../core/constants/app_strings.dart';

enum LibrarySort { added, title, rating, lastRead }

extension LibrarySortLabel on LibrarySort {
  String get label => switch (this) {
        LibrarySort.added => AppStrings.sortAdded,
        LibrarySort.title => AppStrings.sortTitle,
        LibrarySort.rating => AppStrings.sortRating,
        LibrarySort.lastRead => AppStrings.sortLastRead,
      };
}
