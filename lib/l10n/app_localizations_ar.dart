// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Mlord';

  @override
  String get tabLatest => 'الأحدث';

  @override
  String get tabExplore => 'استكشف';

  @override
  String get tabLibrary => 'مكتبتي';

  @override
  String get tabSettings => 'الإعدادات';


  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get undo => 'تراجع';

  @override
  String get latestChapters => 'أحدث الفصول';

  @override
  String get readNow => 'اقرأ الآن';

  @override
  String get addToLibrary => 'أضف إلى المكتبة';

  @override
  String get inLibrary => 'في المكتبة';

  @override
  String get newBadge => 'جديد';

  @override
  String get latestEmptyTitle => 'لا توجد فصول جديدة';

  @override
  String get latestEmptyDescription =>
      'عد قريبًا، ستظهر هنا الفصول الجديدة أولًا.';

  @override
  String get latestErrorTitle => 'تعذر تحميل الأحدث';

  @override
  String get latestErrorDescription =>
      'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';


  @override
  String chapterNumber(String number) {
    return 'الفصل $number';
  }

  @override
  String get detailsStartReading => 'ابدأ القراءة';

  @override
  String get detailsInfoAuthor => 'المؤلف';

  @override
  String get detailsInfoArtist => 'الرسام';

  @override
  String get detailsInfoPublisher => 'الناشر';

  @override
  String get detailsInfoYear => 'سنة الإصدار';

  @override
  String get detailsShowMore => 'عرض المزيد';

  @override
  String get detailsShowLess => 'عرض أقل';

  @override
  String get detailsSort => 'ترتيب الفصول';

  @override
  String get detailsDownloadAll => 'تحميل كل الفصول';

  @override
  String get detailsErrorTitle => 'تعذر تحميل التفاصيل';

  @override
  String get detailsErrorDescription =>
      'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get detailsBack => 'رجوع';

  @override
  String get detailsShare => 'مشاركة';

  @override
  String detailsContinueReading(String chapter) {
    return 'تابع القراءة - الفصل $chapter';
  }

  @override
  String detailsChaptersCount(int count) {
    return 'الفصول ($count)';
  }

  @override
  String detailsDownloadChapter(String chapter) {
    return 'تحميل الفصل $chapter';
  }

  @override
  String get statusOngoing => 'مستمرة';

  @override
  String get statusCompleted => 'مكتملة';

  @override
  String get statusHiatus => 'متوقفة';

  @override
  String get mangaWord => 'مانغا';

  @override
  String get exploreRandom => 'مانجا عشوائية';

  @override
  String get exploreSearchHint => 'ابحث عن مانجا...';

  @override
  String get exploreSuggestions => 'مقترحات';

  @override
  String get exploreResults => 'نتائج البحث';

  @override
  String get exploreNoResultsTitle => 'لا توجد نتائج';

  @override
  String get exploreNoResultsDescription =>
      'جرّب كلمة أخرى أو غيّر خيارات التصفية.';

  @override
  String get exploreErrorTitle => 'تعذر تحميل المانجا';

  @override
  String get filterTitle => 'التصفية';

  @override
  String get filterGenres => 'الأنواع';

  @override
  String get filterStatus => 'الحالة';

  @override
  String get filterYear => 'سنة الإصدار';

  @override
  String get filterSort => 'الترتيب';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterApply => 'تطبيق';

  @override
  String get filterReset => 'إعادة ضبط';

  @override
  String get sortRating => 'الأعلى تقييمًا';

  @override
  String get sortNewest => 'الأحدث';

  @override
  String get sortTitle => 'الاسم';

  @override
  String get librarySectionReading => 'أقرأه حاليًا';

  @override
  String get librarySectionLater => 'لاحقًا';

  @override
  String get librarySectionCompleted => 'مكتمل';

  @override
  String get librarySectionPlanned => 'سأقرأه قريبًا';

  @override
  String get librarySearchHint => 'ابحث في مكتبتك';

  @override
  String get librarySort => 'ترتيب المكتبة';

  @override
  String get sortAdded => 'الأحدث إضافة';

  @override
  String get sortLastRead => 'آخر قراءة';

  @override
  String get libraryEmptyTitleReading => 'لا يوجد ما تقرأه الآن';

  @override
  String get libraryEmptyDescriptionReading => 'أضف مانجا تتابعها لتظهر هنا.';

  @override
  String get libraryEmptyTitleLater => 'قائمة لاحقًا فارغة';

  @override
  String get libraryEmptyDescriptionLater =>
      'احفظ الأعمال التي تريد قراءتها لاحقًا.';

  @override
  String get libraryEmptyTitleCompleted => 'لم تكمل أي عمل بعد';

  @override
  String get libraryEmptyDescriptionCompleted =>
      'الأعمال التي تكملها ستظهر هنا.';

  @override
  String get libraryEmptyTitlePlanned => 'لا توجد أعمال قادمة';

  @override
  String get libraryEmptyDescriptionPlanned => 'أضف مانجا تنوي قراءتها قريبًا.';

  @override
  String get libraryRemoved => 'أُزيلت من المكتبة';

  @override
  String get menuAddToLibrary => 'إضافة إلى المكتبة';

  @override
  String get menuRemoveFromLibrary => 'إزالة من المكتبة';

  @override
  String get menuOpenDetails => 'فتح التفاصيل';

  @override
  String get menuReadLastChapter => 'قراءة آخر فصل';

  @override
  String get menuShare => 'مشاركة';

  @override
  String get menuMoveTo => 'نقل إلى قسم آخر';

  @override
  String get menuMarkCompleted => 'تعليم كمقروءة بالكامل';

  @override
  String get menuContinueReading => 'متابعة القراءة';

  @override
  String get menuStartReading => 'ابدأ القراءة';

  @override
  String get menuReread => 'إعادة القراءة';

  @override
  String libraryLastRead(String chapter) {
    return 'آخر قراءة: الفصل $chapter';
  }

  @override
  String libraryAddedTo(String section) {
    return 'أُضيفت إلى $section';
  }

  @override
  String get timeJustNow => 'الآن';

  @override
  String get timeYesterday => 'أمس';

  @override
  String timeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count دقيقة',
      many: 'قبل $count دقيقة',
      few: 'قبل $count دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
    );
    return '$_temp0';
  }

  @override
  String timeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count ساعة',
      many: 'قبل $count ساعة',
      few: 'قبل $count ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
    );
    return '$_temp0';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String timeWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count أسبوع',
      many: 'قبل $count أسبوعًا',
      few: 'قبل $count أسابيع',
      two: 'قبل أسبوعين',
      one: 'قبل أسبوع',
    );
    return '$_temp0';
  }

  @override
  String timeMonthsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count شهر',
      many: 'قبل $count شهرًا',
      few: 'قبل $count أشهر',
      two: 'قبل شهرين',
      one: 'قبل شهر',
    );
    return '$_temp0';
  }

  @override
  String timeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count سنة',
      many: 'قبل $count سنة',
      few: 'قبل $count سنوات',
      two: 'قبل سنتين',
      one: 'قبل سنة',
    );
    return '$_temp0';
  }

  @override
  String get settingsSectionAppearance => 'المظهر والعرض';

  @override
  String get settingsSectionReader => 'القارئ';

  @override
  String get settingsSectionSources => 'المصادر';

  @override
  String get settingsSectionStorage => 'التنزيل والتخزين';

  @override
  String get settingsSectionNotifications => 'الإشعارات';

  @override
  String get settingsSectionAbout => 'حول';

  @override
  String get settingsUsername => '@lord';

  @override
  String get settingsDisplayName => 'Lord';

  @override
  String get settingsStatsReadingTime => 'وقت القراءة';

  @override
  String get settingsStatsChapters => 'الفصول المقروءة';

  @override
  String get settingsStatsStreak => 'أيام متتالية';

  @override
  String get settingsNotificationsTooltip => 'الإشعارات';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsLanguageEnglish => 'الإنجليزية';

  @override
  String get settingsTheme => 'المظهر';

  @override
  String get settingsThemeDark => 'داكن';

  @override
  String get settingsThemeLight => 'فاتح';

  @override
  String get settingsThemeSystem => 'حسب النظام';

  @override
  String get settingsAmoled => 'وضع Black (AMOLED)';

  @override
  String get settingsAmoledBadge => 'موصى به';

  @override
  String get settingsAmoledDescription => 'خلفية سوداء حقيقية لشاشات AMOLED';

  @override
  String get settingsFontSize => 'حجم الخط';

  @override
  String get settingsFontSmall => 'صغير';

  @override
  String get settingsFontMedium => 'متوسط';

  @override
  String get settingsFontLarge => 'كبير';

  @override
  String get settingsFontXLarge => 'كبير جدًا';

  @override
  String get settingsFontPreview => 'معاينة حجم الخط: قراءة ممتعة مع Mlord';

  @override
  String get settingsReaderSettings => 'إعدادات القارئ';

  @override
  String get settingsSourcesDescription =>
      'فعّل المصادر التي تريد القراءة منها أو أوقفها.';

  @override
  String get settingsSourcesEmptyTitle => 'لا يوجد مصدر مفعّل';

  @override
  String get settingsSourcesEmptyDescription =>
      'فعّل مصدرًا لعرض المانجا في التطبيق.';

  @override
  String get sourceTeamXDescription => 'مانجا عربية من فريق Team X';

  @override
  String get detailsSortHint => 'اضغط مطولًا على عنوان الفصول لتغيير الترتيب';

  @override
  String get sourcesAllOff => 'كل المصادر موقوفة. فعّل مصدرًا من الإعدادات.';

  @override
  String get settingsClearCache => 'مسح ذاكرة الصور المؤقتة';

  @override
  String settingsCacheSize(String size) {
    return '$size ميجابايت';
  }

  @override
  String get settingsClearCacheTitle => 'مسح الذاكرة المؤقتة؟';

  @override
  String get settingsClearCacheMessage =>
      'ستُحذف الصور المحفوظة مؤقتًا، وستُحمَّل مرة أخرى عند الحاجة.';

  @override
  String get settingsClear => 'مسح';

  @override
  String get settingsCacheCleared => 'تم مسح الذاكرة المؤقتة';

  @override
  String get settingsCacheLimit => 'الحد الأقصى للكاش';

  @override
  String settingsCacheLimitOption(String size) {
    return '$size';
  }

  @override
  String get detailsTitleCopied => 'تم نسخ الاسم';

  @override
  String get settingsWifiOnly => 'تحميل الصور عبر Wi-Fi فقط';

  @override
  String get settingsWifiOnlyDescription => 'لن يبدأ التنزيل على بيانات الجوال';

  @override
  String get settingsDownloads => 'إدارة التحميلات';

  @override
  String get settingsNotificationsEnable => 'تفعيل الإشعارات';

  @override
  String get settingsNotificationsChapters => 'فصول جديدة لأعمال مكتبتي';


  @override
  String get settingsNotificationsNote =>
      'يعمل الفحص في الخلفية كل الفترة المختارة، وقد يؤخره النظام لتوفير البطارية.';

  @override
  String settingsVersion(String version) {
    return 'الإصدار $version';
  }




  @override
  String settingsAboutFooter(String version) {
    return 'Mlord • $version';
  }

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsMarkAllRead => 'تعليم الكل كمقروء';

  @override
  String get notificationsDeleteAll => 'حذف الكل';

  @override
  String get notificationsDeleteAllTitle => 'حذف كل الإشعارات؟';

  @override
  String get notificationsDeleteAllMessage =>
      'ستُحذف كل الإشعارات ولا يمكن استعادتها.';

  @override
  String get notificationsEmptyTitle => 'لا توجد إشعارات';

  @override
  String get notificationsEmptyDescription =>
      'ستظهر هنا إشعارات الفصول والتحديثات.';

  @override
  String get notificationsToday => 'اليوم';

  @override
  String get notificationsYesterday => 'أمس';

  @override
  String get notificationsEarlier => 'سابقًا';

  @override
  String get notificationsMarkedAllRead => 'تم تعليم الكل كمقروء';

  @override
  String get notificationsDeleted => 'تم حذف الإشعار';

  @override
  String get notificationNewChapterTitle => 'فصل جديد';

  @override
  String get notificationAppUpdateTitle => 'تحديث التطبيق';

  @override
  String get notificationSystemTitle => 'النظام';

  @override
  String get delete => 'حذف';

  @override
  String get downloadsTitle => 'التنزيلات';

  @override
  String downloadsStorageSummary(String used, String free) {
    return '$used مستخدمة من التنزيلات • $free متاحة';
  }

  @override
  String get downloadsTabActive => 'قيد التنزيل';

  @override
  String get downloadsTabCompleted => 'المكتملة';

  @override
  String get downloadsEmptyActiveTitle => 'لا يوجد تنزيل في هذه اللحظة';

  @override
  String get downloadsEmptyActiveDescription =>
      'ستظهر هنا الفصول التي تبدأ تنزيلها.';

  @override
  String get downloadsEmptyCompletedTitle => 'لا توجد تنزيلات مكتملة';

  @override
  String get downloadsEmptyCompletedDescription => 'ستظهر هنا الفصول المكتملة.';

  @override
  String get downloadsDeleteCompleted => 'حذف كل المكتملة';

  @override
  String get downloadsDeleteCompletedTitle => 'حذف التنزيلات المكتملة؟';

  @override
  String get downloadsDeleteCompletedMessage =>
      'ستُحذف الفصول المكتملة من هذا الجهاز.';

  @override
  String get downloadsCleared => 'تم حذف التنزيلات المكتملة';

  @override
  String get downloadsPause => 'إيقاف مؤقت';

  @override
  String get downloadsResume => 'استئناف';

  @override
  String get downloadsCancel => 'إلغاء';

  @override
  String downloadsChapter(String number) {
    return 'الفصل $number';
  }

  @override
  String get downloadsStatusPending => 'في الانتظار';

  @override
  String get downloadsStatusDownloading => 'جارٍ التنزيل';

  @override
  String get downloadsStatusPaused => 'متوقف مؤقتًا';

  @override
  String get downloadsStatusCompleted => 'اكتمل';

  @override
  String get downloadsStatusFailed => 'فشل';

  @override
  String sizeMb(String value) {
    return '$value ميجابايت';
  }

  @override
  String detailsSelectedCount(int count) {
    return '$count محدد';
  }

  @override
  String get detailsSelectAll => 'تحديد الكل';

  @override
  String get detailsCloseSelection => 'إغلاق التحديد';

  @override
  String get detailsMarkRead => 'تعليم كمقروء';

  @override
  String get detailsMarkUnread => 'تعليم كغير مقروء';

  @override
  String get detailsMarkUpTo => 'تعليم ما قبله كمقروء';

  @override
  String get detailsDownloadShort => 'تحميل';

  @override
  String detailsMarkedRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تعليم $count فصل كمقروء',
      many: 'تم تعليم $count فصلًا كمقروءة',
      few: 'تم تعليم $count فصول كمقروءة',
      two: 'تم تعليم فصلين كمقروءة',
      one: 'تم تعليم فصل واحد كمقروء',
    );
    return '$_temp0';
  }

  @override
  String detailsMarkedUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تعليم $count فصل كغير مقروء',
      many: 'تم تعليم $count فصلًا كغير مقروءة',
      few: 'تم تعليم $count فصول كغير مقروءة',
      two: 'تم تعليم فصلين كغير مقروءة',
      one: 'تم تعليم فصل واحد كغير مقروء',
    );
    return '$_temp0';
  }

  @override
  String sizeGb(String value) {
    return '$value جيجابايت';
  }

  @override
  String get readerChaptersTitle => 'الفصول';

  @override
  String get readerSettingsTitle => 'إعدادات القارئ';

  @override
  String get readerMode => 'وضع القراءة';

  @override
  String get readerModeContinuous => 'متصل';

  @override
  String get readerModePaged => 'صفحة بصفحة';

  @override
  String get readerDirection => 'اتجاه الصفحات';

  @override
  String get readerDirectionRtl => 'يمين إلى يسار';

  @override
  String get readerDirectionLtr => 'يسار إلى يمين';

  @override
  String get readerDirectionVertical => 'عمودي';

  @override
  String get readerImageFit => 'ملاءمة الصورة';

  @override
  String get readerFitWidth => 'عرض الشاشة';

  @override
  String get readerFitHeight => 'ارتفاع الشاشة';

  @override
  String get readerFitOriginal => 'أصلي';

  @override
  String get readerBackground => 'لون الخلفية';

  @override
  String get readerBackgroundBlack => 'أسود';

  @override
  String get readerBackgroundDark => 'رمادي داكن';

  @override
  String get readerBackgroundWhite => 'أبيض';

  @override
  String get readerKeepAwake => 'إبقاء الشاشة مضاءة';

  @override
  String get readerVolumeKeys => 'التمرير بأزرار الصوت';

  @override
  String get readerShowDivider => 'إظهار فاصل الفصل';

  @override
  String get readerAutoHide => 'إخفاء الواجهة تلقائيًا';

  @override
  String get readerHideDelay => 'زمن إخفاء الواجهة';

  @override
  String get readerHideDelayShort => 'قصير';

  @override
  String get readerHideDelayNormal => 'متوسط';

  @override
  String get readerHideDelayLong => 'طويل';

  @override
  String get readerPreviousChapter => 'الفصل السابق';

  @override
  String get readerNextChapter => 'الفصل التالي';

  @override
  String get readerEndTitle => 'وصلت لآخر فصل';

  @override
  String get readerBackToDetails => 'العودة إلى التفاصيل';

  @override
  String get readerChapterError => 'تعذر تحميل الفصل';

  @override
  String get readerEmptyChapter => 'لا توجد صفحات في هذا الفصل';

  @override
  String get readerErrorTitle => 'تعذر فتح القارئ';

  @override
  String get readerErrorDescription =>
      'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get readerOpenChapters => 'قائمة الفصول';

  @override
  String get readerToggleMode => 'تبديل وضع القراءة';

  @override
  String readerPageProgress(int page, int total) {
    return '$page / $total';
  }

  @override
  String readerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get downloadsStatusQueued => 'في الانتظار';

  @override
  String get downloadsStatusWaitingNetwork => 'في انتظار الشبكة';

  @override
  String get downloadsStatusPartial => 'جزئي';

  @override
  String get downloadsStatusCanceled => 'ملغاة';

  @override
  String get downloadsRetry => 'إعادة المحاولة';

  @override
  String get downloadsOpenWork => 'فتح العمل';

  @override
  String get downloadsMoveToFront => 'تقديم في الطابور';

  @override
  String downloadsChaptersTotal(int count) {
    return '$count فصول';
  }

  @override
  String downloadsSpeed(String speed) {
    return '$speed/ث';
  }

  @override
  String downloadsTimeLeft(String time) {
    return 'يتبقى $time';
  }

  @override
  String downloadsDoneOf(int done, int total) {
    return 'اكتمل $done من $total';
  }

  @override
  String get downloadsNotifyRunning => 'جارٍ التنزيل';

  @override
  String get downloadsNotifyComplete => 'اكتمل التنزيل';

  @override
  String get downloadsNotifyFailed => 'تعذر إكمال التنزيل';

  @override
  String get downloadsNoNetwork => 'لا يوجد اتصال بالشبكة';

  @override
  String get downloadsWaitingWifi => 'ينتظر شبكة Wi-Fi';

  @override
  String downloadsSkipped(int count) {
    return 'استُبعدت $count فصول منزّلة أو قيد التنزيل';
  }

  @override
  String downloadsAdded(int count) {
    return 'أُضيفت $count فصول للتنزيل';
  }

  @override
  String get downloadsBusy => 'جارٍ تجهيز التنزيل';

  @override
  String get downloadsNoSpace => 'لا توجد مساحة كافية';

  @override
  String get downloadsFailedSome => 'تعذر تنزيل بعض الفصول';

  @override
  String get downloadsDownload => 'تحميل';

  @override
  String get downloadsDownloaded => 'منزّل';

  @override
  String get downloadsDeleteChapterTitle => 'حذف الفصل المنزّل؟';

  @override
  String get downloadsDeleteChapterMessage => 'سيُحذف هذا الفصل من الجهاز.';

  @override
  String get downloadsDeleteMangaTitle => 'حذف كل فصول هذا العمل؟';

  @override
  String get downloadsDeleteMangaMessage =>
      'ستُحذف كل الفصول المنزّلة لهذا العمل.';

  @override
  String get downloadsDeleted => 'تم حذف التنزيل';

  @override
  String get downloadsDeleteAllDownloads => 'حذف كل التنزيلات';

  @override
  String get downloadsDeleteAllTitle => 'حذف كل التنزيلات؟';

  @override
  String get downloadsDeleteAllMessage =>
      'ستُحذف كل الفصول المنزّلة من الجهاز.';

  @override
  String get downloadsTotalSize => 'الحجم الكلي';

  @override
  String get downloadsConcurrent => 'التنزيلات المتزامنة';

  @override
  String get downloadsNotifications => 'إشعارات التنزيل';

  @override
  String get downloadsPermissions => 'الصلاحيات';

  @override
  String get downloadsPermissionsTitle => 'الإشعارات والعمل في الخلفية';

  @override
  String get downloadsPermissionsSubtitle =>
      'اسمح بالإشعارات والعمل في الخلفية ليكمل التنزيل وتصل إشعارات الفصول.';

  @override
  String get downloadsPermissionNotifications => 'الإشعارات';

  @override
  String get downloadsPermissionNotificationsBody =>
      'لعرض تقدم التنزيل في شريط الإشعارات.';

  @override
  String get downloadsPermissionBattery => 'تعطيل تحسين البطارية';

  @override
  String get downloadsPermissionBatteryBody =>
      'لمنع النظام من إيقاف التنزيل عند إغلاق التطبيق.';

  @override
  String get downloadsPermissionBackground => 'التشغيل التلقائي';

  @override
  String get downloadsPermissionBackgroundBody =>
      'فعّل التشغيل التلقائي من إعدادات الشركة المصنّعة إن أمكن.';

  @override
  String get downloadsPermissionGranted => 'ممنوحة';

  @override
  String get downloadsPermissionDenied => 'غير ممنوحة';

  @override
  String get downloadsPermissionAllow => 'السماح';

  @override
  String get downloadsPermissionLater => 'لاحقًا';

  @override
  String get downloadsPermissionNote =>
      'تُخزَّن الصور في مساحة التطبيق الخاصة.';

  @override
  String get downloadsStorageTitle => 'التخزين';

  @override
  String get downloadsDeleteAll => 'حذف الكل';

  @override
  String get downloadsChapterNotDownloaded => 'الفصل غير منزّل';

  @override
  String get downloadsLibraryTab => 'المنزّلة';

  @override
  String get downloadsLibraryEmptyTitle => 'لا توجد أعمال منزّلة';

  @override
  String get downloadsLibraryEmptyDescription =>
      'نزّل فصولًا من صفحة العمل لتظهر هنا.';

  @override
  String downloadsBadge(String chapters, String size) {
    return '$chapters فصل • $size';
  }

  @override
  String downloadsProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get downloadsReadyOffline => 'متاح دون إنترنت';

  @override
  String get settingsDownloadsStorage => 'حجم التنزيلات';

  @override
  String get downloadsDownloadAll => 'تنزيل الفصول';

  @override
  String get downloadsDeleteSelected => 'حذف المنزّل';

  @override
  String get downloadsSelectAll => 'تحديد الكل';

  @override
  String get downloadsOfflineUnavailable => 'غير متاح في وضع المنزّل';

  @override
  String downloadsDeleteSelectedTitle(int count) {
    return 'حذف $count من الأعمال المنزّلة؟';
  }

  @override
  String downloadsDeleteSelectedMessage(String size) {
    return 'ستُحذف كل الفصول المنزّلة لهذه الأعمال، بما مجموعه $size. لن تتأثر أعمال المكتبة أو التقدم أو الإشارات المرجعية.';
  }

  @override
  String downloadsChaptersRange(String first, String last) {
    return 'الفصول $first–$last';
  }

  @override
  String downloadsOfTotal(String done, String total) {
    return '$done من $total';
  }

  @override
  String get more => 'المزيد';

  @override
  String get latestLoadMoreError => 'تعذر تحميل المزيد - إعادة المحاولة';

  @override
  String get latestEndReached => 'وصلت إلى نهاية القائمة';

  @override
  String chaptersCount(int count) {
    return '$count فصل';
  }

  @override
  String get detailsInfoSource => 'المصدر';

  @override
  String get sourcesActiveBadge => 'نشط';

  @override
  String get sourcesCheck => 'فحص صحة المصادر';

  @override
  String get sourcesChecking => 'جارٍ الفحص…';

  @override
  String get sourcesHealthWorking => 'يعمل';

  @override
  String get sourcesHealthSlow => 'بطيء';

  @override
  String get sourcesHealthDown => 'معطّل';

  @override
  String get sourcesHealthUnknown => 'غير معروف';

  @override
  String sourcesLatency(int ms) {
    return '$ms م.ث';
  }

  @override
  String get sourcesSwitchTitle => 'تبديل المصدر؟';

  @override
  String get sourcesSwitchMessage =>
      'سيتوقف تصفح المصدر الحالي، وتبقى مكتبتك وتنزيلاتك كما هي.';

  @override
  String get sourcesSwitchConfirm => 'تبديل';

  @override
  String get sourcesSwitchSlow => 'هذا المصدر بطيء الآن. هل تريد التبديل إليه؟';

  @override
  String get sourcesSwitchDown =>
      'هذا المصدر لا يستجيب الآن. هل تريد التبديل إليه؟';

  @override
  String get sourcesActiveHint => 'مصدر واحد نشط في كل لحظة.';

  @override
  String get latestSwitchSource => 'تبديل المصدر';

  @override
  String get exploreSwitchSource => 'تبديل المصدر';

  @override
  String get sourcesFailuresHint =>
      'تعذّر الجلب عدة مرات. جرّب مصدرًا آخر من الإعدادات.';

  @override
  String get sourcesUnavailable =>
      'هذا المصدر غير متاح الآن. مكتبتك وتنزيلاتك تعمل كما هي.';

  @override
  String downloadsNotifyProgress(String done, String total, String percent) {
    return 'جارٍ التنزيل • $done من $total • $percent%';
  }

  @override
  String get downloadsNotifyPause => 'إيقاف مؤقت';

  @override
  String get downloadsNotifyResume => 'استئناف';

  @override
  String get downloadsNotifyCancel => 'إلغاء';

  @override
  String downloadsNotifyChapter(String chapter) {
    return 'الفصل $chapter';
  }

  @override
  String get downloadsOptionsTitle => 'خيارات التنزيل';

  @override
  String get downloadsOptionAll => 'تنزيل جميع الفصول غير المنزَّلة';

  @override
  String get downloadsOptionUnread => 'تنزيل جميع الفصول غير المقروءة';

  @override
  String get downloadsOptionRange => 'تحديد مدى';

  @override
  String get downloadsRangeFrom => 'من الفصل';

  @override
  String get downloadsRangeTo => 'إلى الفصل';

  @override
  String downloadsRangeAvailable(String from, String to) {
    return 'المتاح: $from – $to';
  }

  @override
  String downloadsRangeCount(String count) {
    return 'سيتم تنزيل $count فصل';
  }

  @override
  String get downloadsRangeStart => 'ابدأ التنزيل';

  @override
  String get downloadsRangeInvalid =>
      'أدخل رقم فصل صحيحًا، من ≤ إلى وضمن النطاق المتاح';

  @override
  String downloadsExcluded(String count) {
    return 'استُبعدت $count فصول منزّلة بالفعل';
  }

  @override
  String downloadsConfirmMany(String count) {
    return 'سيتم تنزيل $count فصل. هل تريد المتابعة؟';
  }

  @override
  String get downloadsStart => 'بدأ التنزيل';

  @override
  String get downloadsView => 'عرض';

  @override
  String get downloadsDeleteDownload => 'حذف التنزيل';

  @override
  String get downloadsRetryHint => 'إعادة المحاولة تحفظ الصور المكتملة';

  @override
  String get downloadsPermissionNever => 'لا تذكرني';

  @override
  String get downloadsPermissionAlertHint =>
      'لن تظهر إشعارات التقدم بدون إذن الإشعارات.';

  @override
  String get downloadsStatusRunning => 'قيد التنزيل';

  @override
  String downloadsFailedReason(String reason) {
    return 'تعذر بدء التنزيل: $reason';
  }

  @override
  String get downloadsFailedNoProgress => 'فشل: لا يوجد تقدم منذ 30 ثانية';
  @override
  String get notificationsPermissionDeniedHint =>
      'لم يُمنح إذن الإشعارات، لذا بقيت الإشعارات متوقفة.';

  @override
  String get settingsNotificationsInterval => 'تكرار الفحص';

  @override
  String get settingsNotificationsInterval20 => 'كل 20 دقيقة';

  @override
  String get settingsNotificationsInterval60 => 'كل ساعة';

  @override
  String get settingsNotificationsInterval180 => 'كل 3 ساعات';

  @override
  String get downloadsPermissionOemNote =>
      'على بعض الهواتف (Xiaomi وHuawei وOppo وVivo وSamsung) عطّل تحسين البطارية وفعّل التشغيل التلقائي لـ Mlord حتى تصل الإشعارات في وقتها.';

  @override
  String get notifChannelName => 'فصول جديدة';

  @override
  String get notifChannelDescription =>
      'إشعار عند صدور فصل جديد لعمل في مكتبتك.';

  @override
  String notifSingleChapter(String number) {
    return 'الفصل $number متوفر الآن 🎉🎉';
  }

  @override
  String notifTwoChapters(String first, String second) {
    return 'الفصلان $first و$second متوفران الآن 🎉🎉';
  }

  @override
  String notifChapterRange(String from, String to) {
    return 'الفصول $from – $to متوفرة الآن 🎉🎉';
  }

  @override
  String notifManyChapters(String count) {
    return '$count فصول جديدة متوفرة الآن 🎉🎉';
  }

  @override
  String notifSummaryWorks(String count) {
    return '$count أعمال فيها فصول جديدة';
  }

  @override
  String notifMoreWorks(String count) {
    return 'و$count أعمال أخرى';
  }

  @override
  String shareWorkText(String title) {
    return 'اقرأ $title على Mlord';
  }

}
