abstract final class AppStrings {
  static const String appName = 'Mlord';

  static const String tabLatest = 'الأحدث';
  static const String tabExplore = 'استكشف';
  static const String tabLibrary = 'مكتبتي';
  static const String tabSettings = 'الإعدادات';

  static const String comingSoon = 'قريبًا';
  static const String latestDescription = 'ستظهر هنا أحدث الإصدارات فور إضافتها.';
  static const String exploreDescription = 'ستجد هنا تصفح المانجا والبحث عنها.';
  static const String libraryDescription = 'ستُحفظ أعمالك المفضلة هنا.';
  static const String settingsDescription = 'ستُتاح لك خيارات التطبيق هنا.';

  // Latest screen
  static const String latestChapters = 'أحدث الفصول';
  static const String viewAll = 'عرض الكل';
  static const String readNow = 'اقرأ الآن';
  static const String addToLibrary = 'أضف إلى المكتبة';
  static const String inLibrary = 'في المكتبة';
  static const String newBadge = 'جديد';
  static const String latestEmptyTitle = 'لا توجد فصول جديدة';
  static const String latestEmptyDescription =
      'عد قريبًا، ستظهر هنا الفصول الجديدة أولًا.';
  static const String latestErrorTitle = 'تعذر تحميل الأحدث';
  static const String latestErrorDescription =
      'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';
  static const String retry = 'إعادة المحاولة';
  static const String mangaDetailsSoon =
      'ستظهر تفاصيل المانجا والفصول في مرحلة قادمة.';
  static const String genresSeparator = ' • ';

  static String chapterNumber(int number) => 'الفصل $number';

  // Manga details
  static const String detailsStartReading = 'ابدأ القراءة';
  static const String detailsInfoAuthor = 'المؤلف';
  static const String detailsInfoArtist = 'الرسام';
  static const String detailsInfoPublisher = 'الناشر';
  static const String detailsInfoYear = 'سنة الإصدار';
  static const String detailsShowMore = 'عرض المزيد';
  static const String detailsShowLess = 'عرض أقل';

  static const String detailsSort = 'ترتيب الفصول';
  static const String detailsDownloadAll = 'تحميل كل الفصول';
  static const String detailsErrorTitle = 'تعذر تحميل التفاصيل';
  static const String detailsErrorDescription =
      'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';
  static const String readerComingSoon = 'القارئ - قريبًا';
  static const String detailsBack = 'رجوع';
  static const String detailsShare = 'مشاركة';
  static const String readerDescription =
      'ستتمكن من قراءة الفصول هنا في مرحلة قادمة.';

  static String detailsContinueReading(int chapter) =>
      'تابع القراءة - الفصل $chapter';
  static String detailsChaptersCount(int count) => 'الفصول ($count)';
  static String detailsRating(double rating) => rating.toStringAsFixed(1);
  static String detailsDownloadChapter(int chapter) =>
      'تحميل الفصل $chapter';

  // Status
  static const String statusOngoing = 'مستمرة';
  static const String statusCompleted = 'مكتملة';
  static const String statusHiatus = 'متوقفة';

  // Explore
  static const String mangaWord = 'مانغا';
  static const String exploreRandom = 'مانجا عشوائية';
  static const String exploreSearchHint = 'ابحث عن مانجا...';
  static const String exploreSuggestions = 'مقترحات';
  static const String exploreResults = 'نتائج البحث';
  static const String exploreNoResultsTitle = 'لا توجد نتائج';
  static const String exploreNoResultsDescription =
      'جرّب كلمة أخرى أو غيّر خيارات التصفية.';
  static const String exploreErrorTitle = 'تعذر تحميل المانجا';

  // Filters
  static const String filterTitle = 'التصفية';
  static const String filterGenres = 'الأنواع';
  static const String filterStatus = 'الحالة';
  static const String filterYear = 'سنة الإصدار';
  static const String filterSort = 'الترتيب';
  static const String filterAll = 'الكل';
  static const String filterApply = 'تطبيق';
  static const String filterReset = 'إعادة ضبط';
  static const String sortRating = 'الأعلى تقييمًا';
  static const String sortNewest = 'الأحدث';
  static const String sortTitle = 'الاسم';

  // Library
  static const String librarySectionReading = 'أقرأه حاليًا';
  static const String librarySectionLater = 'لاحقًا';
  static const String librarySectionCompleted = 'مكتمل';
  static const String librarySectionPlanned = 'سأقرأه قريبًا';
  static const String librarySearchHint = 'ابحث في مكتبتك';
  static const String librarySort = 'ترتيب المكتبة';
  static const String sortAdded = 'الأحدث إضافة';
  static const String sortLastRead = 'آخر قراءة';
  static const String libraryEmptyTitleReading = 'لا يوجد ما تقرأه الآن';
  static const String libraryEmptyDescriptionReading =
      'أضف مانجا تتابعها لتظهر هنا.';
  static const String libraryEmptyTitleLater = 'قائمة لاحقًا فارغة';
  static const String libraryEmptyDescriptionLater =
      'احفظ الأعمال التي تريد قراءتها لاحقًا.';
  static const String libraryEmptyTitleCompleted = 'لم تكمل أي عمل بعد';
  static const String libraryEmptyDescriptionCompleted =
      'الأعمال التي تكملها ستظهر هنا.';
  static const String libraryEmptyTitlePlanned = 'لا توجد أعمال قادمة';
  static const String libraryEmptyDescriptionPlanned =
      'أضف مانجا تنوي قراءتها قريبًا.';
  static const String libraryRemoved = 'أُزيلت من المكتبة';
  static const String undo = 'تراجع';

  // Menus
  static const String menuAddToLibrary = 'إضافة إلى المكتبة';
  static const String menuRemoveFromLibrary = 'إزالة من المكتبة';
  static const String menuOpenDetails = 'فتح التفاصيل';
  static const String menuReadLastChapter = 'قراءة آخر فصل';
  static const String menuShare = 'مشاركة';
  static const String menuMoveTo = 'نقل إلى قسم آخر';
  static const String menuMarkCompleted = 'تعليم كمقروءة بالكامل';
  static const String menuContinueReading = 'متابعة القراءة';
  static const String menuStartReading = 'ابدأ القراءة';
  static const String menuReread = 'إعادة القراءة';

  static String libraryLastRead(int chapter) => 'آخر قراءة: الفصل $chapter';
  static String libraryAddedTo(String section) => 'أُضيفت إلى $section';

  // Relative time
  static const String timeJustNow = 'الآن';
  static const String timeYesterday = 'أمس';
  static String timeMinutesAgo(int minutes) =>
      minutes == 1 ? 'قبل دقيقة' : 'قبل $minutes دقائق';
  static String timeHoursAgo(int hours) =>
      hours == 1 ? 'قبل ساعة' : hours == 2 ? 'قبل ساعتين' : 'قبل $hours ساعات';
  static String timeDaysAgo(int days) =>
      days == 1 ? 'قبل يوم' : days == 2 ? 'قبل يومين' : 'قبل $days أيام';
  static String timeWeeksAgo(int weeks) =>
      weeks == 1 ? 'قبل أسبوع' : weeks == 2 ? 'قبل أسبوعين' : 'قبل $weeks أسابيع';
  static String timeMonthsAgo(int months) =>
      months == 1 ? 'قبل شهر' : months == 2 ? 'قبل شهرين' : 'قبل $months أشهر';
  static String timeYearsAgo(int years) =>
      years == 1 ? 'قبل سنة' : years == 2 ? 'قبل سنتين' : 'قبل $years سنوات';
}
