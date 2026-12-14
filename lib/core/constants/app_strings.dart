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
  static const String detailsStatusOngoing = 'مستمرة';
  static const String detailsStatusCompleted = 'مكتملة';
  static const String detailsStatusHiatus = 'متوقفة';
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
