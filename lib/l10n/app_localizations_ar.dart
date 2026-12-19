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

  @override
  String get accountGuestTitle => 'سجّل الدخول لحفظ حسابك';

  @override
  String get accountGuestSubtitle => 'أنشئ حسابًا لمتابعة ملفك الشخصي على أي جهاز.';

  @override
  String get authSignIn => 'تسجيل الدخول';

  @override
  String get authSignUp => 'إنشاء حساب';

  @override
  String get authContinueGuest => 'المتابعة كضيف';

  @override
  String get authEmail => 'البريد الإلكتروني';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get authShowPassword => 'إظهار كلمة المرور';

  @override
  String get authHidePassword => 'إخفاء كلمة المرور';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authContinueGoogle => 'المتابعة باستخدام Google';

  @override
  String get authLoginTitle => 'أهلًا بعودتك';

  @override
  String get authLoginSubtitle => 'سجّل الدخول لمتابعة حسابك.';

  @override
  String get authNoAccount => 'ليس لديك حساب؟';

  @override
  String get authHaveAccount => 'لديك حساب بالفعل؟';

  @override
  String get authSignUpTitle => 'أنشئ حسابك';

  @override
  String get authSignUpSubtitle => 'خطوة واحدة وتبدأ رحلتك مع Mlord.';

  @override
  String get authDisplayName => 'اسم العرض';

  @override
  String get authUsername => 'اسم المستخدم';

  @override
  String get authUsernameHint => '3–20 حرفًا إنجليزيًا أو أرقامًا أو _ أو .';

  @override
  String get authEmailInvalid => 'أدخل بريدًا إلكترونيًا صحيحًا.';

  @override
  String get authPasswordMin => 'كلمة المرور يجب أن تكون 8 أحرف على الأقل.';

  @override
  String get authPasswordWeak => 'ضعيفة';

  @override
  String get authPasswordMedium => 'متوسطة';

  @override
  String get authPasswordStrong => 'قوية';

  @override
  String get authPasswordStrengthLabel => 'قوة كلمة المرور';

  @override
  String get authPasswordMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get authDisplayNameRequired => 'أدخل اسم العرض.';

  @override
  String get authDisplayNameTooLong => 'اسم العرض طويل جدًا.';

  @override
  String get usernameInvalidEmpty => 'أدخل اسم المستخدم.';

  @override
  String get usernameInvalidTooShort => 'اسم المستخدم قصير جدًا (3 أحرف على الأقل).';

  @override
  String get usernameInvalidTooLong => 'اسم المستخدم طويل جدًا (20 حرفًا كحد أقصى).';

  @override
  String get usernameInvalidChars => 'استخدم أحرفًا إنجليزية صغيرة وأرقامًا و _ و . فقط.';

  @override
  String get usernameInvalidDots => 'لا يبدأ أو ينتهي اسم المستخدم بنقطة، ولا يحتوي نقطتين متتاليتين.';

  @override
  String get usernameInvalidReserved => 'اسم المستخدم محجوز. اختر اسمًا آخر.';

  @override
  String get usernameChecking => 'جارٍ التحقق...';

  @override
  String get usernameAvailable => 'اسم المستخدم متاح';

  @override
  String get usernameTaken => 'اسم المستخدم مأخوذ';

  @override
  String get usernameCheckFailed => 'تعذر التحقق. حاول مرة أخرى.';

  @override
  String get usernameSuggestionsTitle => 'اقتراحات متاحة';

  @override
  String get authTermsPrefix => 'أوافق على ';

  @override
  String get authTermsLink => 'الشروط وسياسة الخصوصية';

  @override
  String get authAgeConfirm => 'أؤكد أن عمري 13 سنة أو أكثر.';

  @override
  String get authTermsRequired => 'يجب الموافقة على الشروط وسياسة الخصوصية.';

  @override
  String get authAgeRequired => 'يجب تأكيد العمر (13 سنة أو أكثر).';

  @override
  String get authVerifyTitle => 'أكد بريدك الإلكتروني';

  @override
  String get authVerifySubtitle => 'أرسلنا رابط تأكيد إلى';

  @override
  String get authVerifyInstruction => 'افتح الرابط في البريد لتأكيد الحساب. ستتقدم هذه الشاشة تلقائيًا.';

  @override
  String get authVerifyContinue => 'لقد أكدت بريدي';

  @override
  String get authVerifyNotYet => 'لم يتم تأكيد البريد بعد. افتح الرابط في بريدك ثم حاول مرة أخرى.';

  @override
  String get authResend => 'إعادة الإرسال';

  @override
  String authResendIn(String seconds) {
    return 'إعادة الإرسال بعد ${seconds} ثانية';
  }

  @override
  String get authResendSent => 'إذا كان البريد يحتاج تأكيدًا، أرسلنا رابطًا جديدًا.';

  @override
  String get authChangeEmailBack => 'تغيير البريد / رجوع';

  @override
  String get authForgotTitle => 'استعادة كلمة المرور';

  @override
  String get authForgotSubtitle => 'أدخل بريدك وسنرسل رابط إعادة التعيين.';

  @override
  String get authSendLink => 'إرسال الرابط';

  @override
  String get authResetSent => 'إن كان هذا البريد مسجلًا، فسيصلك رابط إعادة التعيين.';

  @override
  String get authResetPasswordTitle => 'كلمة مرور جديدة';

  @override
  String get authResetPasswordSubtitle => 'اختر كلمة مرور قوية لحسابك.';

  @override
  String get authSavePassword => 'حفظ كلمة المرور';

  @override
  String get authPasswordUpdated => 'تم تحديث كلمة المرور.';

  @override
  String get authLoginFailed => 'تعذر تسجيل الدخول.';

  @override
  String get authSignUpFailed => 'تعذر إنشاء الحساب.';

  @override
  String get authErrorInvalidCredentials => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authErrorEmailNotConfirmed => 'أكد بريدك الإلكتروني أولًا.';

  @override
  String get authErrorRateLimited => 'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.';

  @override
  String get authErrorNetwork => 'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get authErrorEmailTaken => 'هذا البريد مستخدم بالفعل.';

  @override
  String get authErrorWeakPassword => 'كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل مع مزيج أقوى.';

  @override
  String get authErrorSamePassword => 'كلمة المرور الجديدة يجب أن تختلف عن الحالية.';

  @override
  String get authErrorWrongPassword => 'كلمة المرور الحالية غير صحيحة.';

  @override
  String get authErrorGoogleUnavailable => 'تسجيل الدخول بـ Google غير متاح حاليًا.';

  @override
  String get authErrorCancelled => 'تم إلغاء العملية.';

  @override
  String get authErrorUnavailable => 'المصادقة غير متاحة حاليًا. حاول لاحقًا.';

  @override
  String get authErrorTooManyAttempts => 'حاولت عدة مرات. انتظر دقيقة ثم أعد المحاولة.';

  @override
  String authLockedCountdown(String seconds) {
    return 'الانتظار: ${seconds} ثانية';
  }

  @override
  String get authErrorEmailInvalid => 'البريد الإلكتروني غير صحيح.';

  @override
  String get authErrorUnknown => 'حدث خطأ غير متوقع. حاول مرة أخرى.';

  @override
  String get authErrorLastIdentity => 'لا يمكن فك ربط Google لأنه طريقة الدخول الوحيدة.';

  @override
  String get authErrorDeleteFailed => 'تعذر حذف الحساب. حاول مرة أخرى.';

  @override
  String get authErrorSignInRequired => 'سجّل الدخول أولًا.';

  @override
  String get authNext => 'التالي';

  @override
  String get authPasswordReqLength => '8 أحرف أو أكثر';

  @override
  String get authPasswordReqNumber => 'رقم';

  @override
  String get authPasswordMatch => 'كلمتا المرور متطابقتان';

  @override
  String authEmailSuggestion(String email) {
    return 'هل تقصد $email؟';
  }

  @override
  String get authGoogleNotConfigured => 'إعداد الدخول عبر Google غير مكتمل.';

  @override
  String get authErrorGoogleConfig => 'إعداد الدخول عبر Google غير صحيح.';

  @override
  String get authErrorGoogleInUse => 'حساب Google هذا مرتبط بحساب آخر.';

  @override
  String get authErrorReauthRequired => 'سجّل الدخول مرة أخرى ثم أعد المحاولة.';

  @override
  String get authCompleteTitle => 'أكمل ملفك الشخصي';

  @override
  String get authCompleteSubtitle => 'اختر اسم مستخدم واسم عرض لإتمام حساب Google.';

  @override
  String get authCompleteSubmit => 'إتمام';

  @override
  String get authCompleteFailed => 'تعذر حفظ الملف الشخصي.';

  @override
  String get welcomeTagline => 'اقرأ وتابع واحفظ مكتبتك على أي جهاز.';

  @override
  String get welcomeSkip => 'المتابعة كضيف';

  @override
  String get authBirthDate => 'تاريخ الميلاد';

  @override
  String get authBirthDateHint => 'اختر التاريخ';

  @override
  String get authBirthDateRequired => 'أدخل تاريخ ميلادك.';

  @override
  String get authBirthDateInvalid => 'أدخل تاريخ ميلاد صحيحًا.';

  @override
  String get authBirthDateUnderage => 'يجب أن يكون عمرك 13 سنة أو أكثر.';

  @override
  String get authCountry => 'الدولة (اختياري)';

  @override
  String get authCountrySearch => 'ابحث عن دولة';

  @override
  String get authCountryClear => 'مسح';

  @override
  String get authNoResults => 'لا توجد نتائج';

  @override
  String get authGender => 'الجنس (اختياري)';

  @override
  String get authPasswordReqLetter => 'حرف';

  @override
  String get authDisplayNameMin => 'اسم العرض من 2 إلى 30 حرفًا.';

  @override
  String get guestLibraryTitle => 'سجّل الدخول لاستخدام مكتبتك';

  @override
  String get guestLibraryLater => 'لاحقًا';

  @override
  String get profileBirthDate => 'تاريخ الميلاد';

  @override
  String get profileEditBirthDate => 'تعديل تاريخ الميلاد';

  @override
  String get profileSecurity => 'أمان الحساب';

  @override
  String get profileCompletionTitle => 'أضف صورة أو نبذة قصيرة إلى ملفك';

  @override
  String get profileCompletionAction => 'أكمل الملف';

  @override
  String get profileCompletionHide => 'إخفاء';

  @override
  String get appLockTitle => 'قفل التطبيق';

  @override
  String get appLockDescription => 'استخدم البصمة أو الوجه عند فتح التطبيق';

  @override
  String get appLockUnlockTitle => 'التطبيق مقفل';

  @override
  String get appLockUnlockAction => 'فتح';

  @override
  String get appLockUnavailable => 'فتح بالبصمة غير متاح على هذا الجهاز.';

  @override
  String get appLockEnabled => 'تم تفعيل قفل التطبيق.';

  @override
  String get appLockDisabled => 'تم إيقاف قفل التطبيق.';

  @override
  String get onboardingTitle => 'عرّفنا بنفسك';

  @override
  String get onboardingSubtitle => 'خطوة اختيارية يمكنك تخطيها الآن وتعديلها لاحقًا.';

  @override
  String get onboardingPhoto => 'الصورة الشخصية';

  @override
  String get onboardingGenres => 'الأنواع المفضلة';

  @override
  String get onboardingBio => 'نبذة';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingDone => 'ابدأ القراءة';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get profileEditAvatar => 'تغيير الصورة';

  @override
  String get profileRemoveAvatar => 'حذف الصورة';

  @override
  String get profilePresetAvatars => 'أفاتار جاهز';

  @override
  String get profileUploadPhoto => 'رفع من المعرض';

  @override
  String get profilePhotoUploading => 'جارٍ رفع الصورة...';

  @override
  String get profilePhotoUpdated => 'تم تحديث الصورة.';

  @override
  String get profilePhotoFailed => 'تعذر تحديث الصورة.';

  @override
  String get profilePhotoPermission => 'يلزم السماح بالوصول إلى الصور.';

  @override
  String get profilePhotoPickerFailed => 'تعذر فتح المعرض.';

  @override
  String get profileInfoSection => 'المعلومات الأساسية';

  @override
  String get profileAccountSection => 'الحساب والأمان';

  @override
  String get profileConnectionsSection => 'الحسابات المربوطة';

  @override
  String get profileDangerSection => 'منطقة الخطر';

  @override
  String get profileBioHint => 'اكتب نبذة قصيرة عنك (160 حرفًا كحد أقصى)';

  @override
  String get profileGenres => 'الأنواع المفضلة';

  @override
  String get profileCountry => 'الدولة (اختياري)';

  @override
  String get profileGender => 'الجنس (اختياري)';

  @override
  String get profileGenderMale => 'ذكر';

  @override
  String get profileGenderFemale => 'أنثى';

  @override
  String get profileGenderOther => 'آخر';

  @override
  String get profileGenderUnset => 'بدون تحديد';

  @override
  String get profileEmail => 'البريد الإلكتروني';

  @override
  String get profileEmailVerified => 'مؤكد';

  @override
  String get profileEmailUnverified => 'غير مؤكد';

  @override
  String profileJoined(String date) {
    return 'عضو منذ ${date}';
  }

  @override
  String get profileChangeEmail => 'تغيير البريد الإلكتروني';

  @override
  String get profileChangeEmailSubtitle => 'سنرسل رابط تأكيد إلى البريد الجديد.';

  @override
  String get profileNewEmail => 'البريد الجديد';

  @override
  String get profileChangeEmailSent => 'أرسلنا رابط تأكيد إلى بريدك الجديد.';

  @override
  String get profileChangePassword => 'تغيير كلمة المرور';

  @override
  String get profileCurrentPassword => 'كلمة المرور الحالية';

  @override
  String get profileNewPassword => 'كلمة المرور الجديدة';

  @override
  String get profileChangePasswordDone => 'تم تغيير كلمة المرور.';

  @override
  String profileUsernameNextChange(String date) {
    return 'يمكنك التغيير مرة أخرى بعد ${date}';
  }

  @override
  String get profileUsernameChanged => 'تم تغيير اسم المستخدم.';

  @override
  String get profileProfileUpdated => 'تم حفظ التغييرات.';

  @override
  String get profileEditDisplayName => 'تعديل اسم العرض';

  @override
  String get profileEditBio => 'تعديل النبذة';

  @override
  String get profileEditGenres => 'اختر الأنواع';

  @override
  String get profileEditCountry => 'الدولة';

  @override
  String get profileEditGender => 'الجنس';

  @override
  String get profileSave => 'حفظ';

  @override
  String get profileLinkGoogle => 'ربط Google';

  @override
  String get profileUnlinkGoogle => 'فك ربط Google';

  @override
  String get profileGoogleLinked => 'حساب Google مربوط';

  @override
  String get profileGoogleNotLinked => 'غير مربوط';

  @override
  String get profileLinkGoogleSuccess => 'تم ربط حساب Google.';

  @override
  String get profileLinkGoogleFailed => 'تعذر ربط حساب Google.';

  @override
  String get profileUnlinkGoogleSuccess => 'تم فك ربط حساب Google.';

  @override
  String get profileUnlinkGoogleTitle => 'فك ربط Google؟';

  @override
  String get profileUnlinkGoogleMessage => 'لن تتمكن من الدخول بـ Google بعد ذلك.';

  @override
  String get profileEmailPassword => 'البريد وكلمة المرور';

  @override
  String get profileSignOut => 'تسجيل الخروج';

  @override
  String get profileSignOutTitle => 'تسجيل الخروج؟';

  @override
  String get profileSignOutMessage => 'ستبقى مكتبتك وتنزيلاتك على هذا الجهاز.';

  @override
  String get profileDeleteAccount => 'حذف الحساب';

  @override
  String get profileDeleteWarningTitle => 'حذف الحساب نهائيًا؟';

  @override
  String get profileDeleteWarningMessage => 'سيُحذف ملفك وصورتك وبريدك ولا يمكن التراجع. تبقى مكتبتك وتنزيلاتك المحلية.';

  @override
  String get profileDeleteContinue => 'متابعة';

  @override
  String get profileDeleteConfirmTitle => 'تأكيد الحذف';

  @override
  String profileDeleteConfirmMessage(String handle) {
    return 'اكتب ${handle} للتأكيد.';
  }

  @override
  String get profileDeleteButton => 'حذف نهائي';

  @override
  String get profileDeleteDone => 'تم حذف الحساب.';

  @override
  String get aboutTerms => 'الشروط والأحكام';

  @override
  String get aboutPrivacy => 'سياسة الخصوصية';

  @override
  String get legalTermsTitle => 'الشروط والأحكام';

  @override
  String get legalPrivacyTitle => 'سياسة الخصوصية';

  @override
  String legalLastUpdated(String date) {
    return 'آخر تحديث: ${date}';
  }

  @override
  String get legalTermsBody => 'باستخدامك تطبيق Mlord فإنك توافق على هذه الشروط.\n\n1. العمر: يجب أن يكون عمرك 13 سنة على الأقل لإنشاء حساب أو استخدام ميزات الحساب.\n\n2. الحساب: أنت مسؤول عن الحفاظ على سرية كلمة المرور وعن كل نشاط يجري عبر حسابك. اسم المستخدم فريد ويتبع قواعد الاستخدام العادل، ولا يجوز انتحال شخصية الآخرين.\n\n3. المحتوى: المانجا تُعرض من مصادر خارجية. أنت مسؤول عن استخدام التطبيق بما يتوافق مع القوانين المحلية وحقوق أصحاب الأعمال.\n\n4. التعديل والإيقاف: يحق لنا تعديل هذه الشروط أو إيقاف حساب يخالفها، مع إشعارك عند الإمكان. يمكنك حذف حسابك في أي وقت من شاشة الملف الشخصي.\n\n5. الخدمة: قد تتوقف بعض الميزات مؤقتًا للصيانة أو لأسباب خارجة عن إرادتنا. يُقدَّم التطبيق كما هو دون ضمانات.\n\n6. التواصل: للاستفسارات المتعلقة بهذه الشروط تواصل معنا عبر وسائل التواصل المذكورة في صفحة التطبيق.';

  @override
  String get legalPrivacyBody => 'نحافظ على خصوصيتك. توضح هذه السياسة ما نجمعه وكيف نستخدمه.\n\nالبيانات التي نجمعها: البريد الإلكتروني، واسم المستخدم واسم العرض، والصورة الشخصية أو الأفاتار، والنبذة والأنواع المفضلة والدولة والجنس إن أدخلتها، مع تاريخ قبول الشروط وتأكيد العمر.\n\nمزامنة بيانات الحساب: عند تسجيل الدخول وتفعيل «مزامنة بياناتي» نرفع إلى Firebase نسخة من مكتبتك (بيانات المانجا الظاهرة وتصنيفها) وتقدم القراءة والفصول المقروءة والإشارات وسجل القراءة وإحصاءات القراءة اليومية وإعدادات العرض والقراءة فقط. لا نرفع التنزيلات ولا الملفات المؤقتة ولا مسارات الجهاز ولا إعدادات الإشعارات ولا مصدر القراءة المختار. كل صف مرتبط بحسابك وقواعد أمان Firebase تمنع أي مستخدم آخر من قراءته.\n\nالخدمة المستخدمة: نستخدم Firebase للمصادقة وتخزين ملفك الشخصي وصورتك وبيانات المزامنة. تُحفظ جلسة الدخول مشفّرة على جهازك.\n\nالاستخدام: تُستخدم البيانات فقط لتشغيل حسابك وعرض ملفك الشخصي ومزامنة مكتبتك بين أجهزتك. لا نبيع بياناتك ولا نشاركها لأغراض إعلانية.\n\nالاحتفاظ والحذف: يمكنك تعديل بياناتك أو تصدير نسخة JSON منها من شاشة الملف الشخصي. عند حذف حسابك تُحذف ملفاتك وبياناتك في السحابة فورًا وتعود التطبيق إلى وضع الضيف مع بقاء النسخة المحلية حتى تحذفها. عند تسجيل الخروج يمكنك اختيار الاحتفاظ بالبيانات المحلية أو حذف بيانات الحساب من الجهاز.\n\nالأمان والعمر: نطبّق صلاحيات وصول تمنع الآخرين من قراءة ملفك أو بيانات مزامنتك. الحساب لمن عمره 13 سنة على الأقل.\n\nالتواصل: للاستفسارات المتعلقة بالخصوصية تواصل معنا عبر وسائل التواصل المذكورة في صفحة التطبيق.';

  @override
  String get genreAction => 'أكشن';

  @override
  String get genreAdventure => 'مغامرة';

  @override
  String get genreComedy => 'كوميديا';

  @override
  String get genreDrama => 'دراما';

  @override
  String get genreFantasy => 'فانتازيا';

  @override
  String get genreHorror => 'رعب';

  @override
  String get genreMystery => 'غموض';

  @override
  String get genreRomance => 'رومانسية';

  @override
  String get genreSciFi => 'خيال علمي';

  @override
  String get genreSliceOfLife => 'شريحة من الحياة';

  @override
  String get genreSports => 'رياضة';

  @override
  String get genreThriller => 'إثارة';

  @override
  String get authOr => 'أو';

  @override
  String get settingsSectionSync => 'مزامنة البيانات';

  @override
  String get syncSwitchTitle => 'مزامنة بياناتي';

  @override
  String get syncSwitchSubtitle => 'المكتبة والتقدم والإشارات والإعدادات';

  @override
  String get syncStatusTitle => 'حالة المزامنة';

  @override
  String get syncStatusDisabled => 'المزامنة متوقفة';

  @override
  String get syncStatusNeedsRelogin => 'يلزم تسجيل الدخول من جديد';

  @override
  String get syncStatusSyncing => 'جارٍ المزامنة…';

  @override
  String get syncStatusOffline => 'غير متصل — سيُرفع كل شيء لاحقًا';

  @override
  String syncStatusPending(int count) {
    return 'بانتظار الرفع: ${count}';
  }

  @override
  String get syncStatusNever => 'لم تتم المزامنة بعد';

  @override
  String get syncStatusJustNow => 'آخر مزامنة: الآن';

  @override
  String get syncStatusMinuteOne => 'آخر مزامنة: قبل دقيقة';

  @override
  String get syncStatusMinuteTwo => 'آخر مزامنة: قبل دقيقتين';

  @override
  String syncStatusMinutes(int count) {
    return 'آخر مزامنة: قبل ${count} دقائق';
  }

  @override
  String get syncStatusHourOne => 'آخر مزامنة: قبل ساعة';

  @override
  String get syncStatusHourTwo => 'آخر مزامنة: قبل ساعتين';

  @override
  String syncStatusHours(int count) {
    return 'آخر مزامنة: قبل ${count} ساعات';
  }

  @override
  String get syncStatusDayOne => 'آخر مزامنة: قبل يوم';

  @override
  String get syncStatusDayTwo => 'آخر مزامنة: قبل يومين';

  @override
  String syncStatusDays(int count) {
    return 'آخر مزامنة: قبل ${count} أيام';
  }

  @override
  String get syncNow => 'مزامنة الآن';

  @override
  String get syncResync => 'إعادة مزامنة كاملة';

  @override
  String get syncResyncSubtitle => 'رفع المعلّق ثم تنزيل كل البيانات من السحابة';

  @override
  String get syncResyncTitle => 'إعادة مزامنة كاملة؟';

  @override
  String get syncResyncMessage => 'ستُرفع التغييرات المعلّقة أولًا ثم تُنزّل نسخة كاملة من بيانات حسابك وتُدمج محليًا.';

  @override
  String get syncResyncConfirm => 'إعادة المزامنة';

  @override
  String get syncEnableBacklogTitle => 'توجد تغييرات معلّقة';

  @override
  String syncEnableBacklogMessage(int count) {
    return 'توجد ${count} تغييرات محلية لم تُرفع بعد. هل تريد رفعها الآن؟';
  }

  @override
  String get syncUploadNow => 'رفع الآن';

  @override
  String get syncUploadLater => 'لاحقًا';

  @override
  String get syncToastFirstSuccess => 'تمت مزامنة بياناتك.';

  @override
  String get syncToastNeedsRelogin => 'انتهت الجلسة. سجّل الدخول من جديد لمتابعة المزامنة.';

  @override
  String get syncConflictTitle => 'بيانات على الجهاز وعلى الحساب';

  @override
  String get syncConflictMessage => 'يوجد كتاب محفوظ وتقدم قراءة على هذا الجهاز، وبيانات أخرى في حسابك. اختر كيف تدمجها.';

  @override
  String get syncConflictDifferentTitle => 'جهاز عليه بيانات حساب آخر';

  @override
  String get syncConflictDifferentMessage => 'هذا الجهاز يحتوي بيانات مستخدم سابق. اختر كيف تتابع دون خلط البيانات.';

  @override
  String get syncChoiceMerge => 'دمج البيانات';

  @override
  String get syncChoiceMergeDesc => 'الأحدث يفوز لكل كتاب، وفصول القراءة تُجمع دون فقدان.';

  @override
  String get syncChoiceAccountOnly => 'بيانات الحساب فقط';

  @override
  String get syncChoiceAccountOnlyDesc => 'يُستبدل ما على الجهاز ببيانات الحساب.';

  @override
  String get syncChoiceDeviceOnly => 'بيانات الجهاز فقط';

  @override
  String get syncChoiceDeviceOnlyDesc => 'تُستبدل بيانات الحساب بما على الجهاز.';

  @override
  String get syncChoiceRemoveLocal => 'حذف البيانات المحلية';

  @override
  String get syncChoiceRemoveLocalDesc => 'يُحذف ما على الجهاز من مكتبة وتقدم وإعدادات، وتبقى بيانات الحساب.';

  @override
  String get syncConfirmAccountOnlyTitle => 'استبدال البيانات المحلية؟';

  @override
  String get syncConfirmAccountOnlyMessage => 'سيُحذف ما على هذا الجهاز من مكتبة وتقدم وإعدادات وتظهر بيانات الحساب بدلًا منها.';

  @override
  String get syncConfirmAccountOnlyConfirm => 'استبدال المحلي';

  @override
  String get syncConfirmDeviceOnlyTitle => 'استبدال بيانات الحساب؟';

  @override
  String get syncConfirmDeviceOnlyMessage => 'ستُحذف بيانات حسابك في السحابة وتُرفع بيانات هذا الجهاز بدلًا منها.';

  @override
  String get syncConfirmDeviceOnlyConfirm => 'استبدال الحساب';

  @override
  String get syncDefaultBadge => 'افتراضي';

  @override
  String get syncFooter => 'تُزامن المكتبة والتقدم والفصول المقروءة والإشارات والسجل والإحصاءات اليومية وإعدادات العرض والقراءة. لا تُزامن التنزيلات ولا إعدادات الجهاز.';

  @override
  String get syncExportTitle => 'تصدير بياناتي';

  @override
  String get syncExportSubtitle => 'ملف JSON بالمكتبة والتقدم والإشارات';

  @override
  String get syncExportShareText => 'نسخة من بياناتي في Mlord';

  @override
  String get syncExportFailed => 'تعذّر تصدير البيانات';

  @override
  String get profileSignOutChooseMessage => 'اختر ما يحدث للبيانات المحلية على هذا الجهاز.';

  @override
  String get profileSignOutKeepLocal => 'الاحتفاظ بالبيانات كضيف';

  @override
  String get profileSignOutKeepLocalDesc => 'تبقى المكتبة والتقدم والإعدادات على الجهاز دون مزامنة.';

  @override
  String get profileSignOutWipeLocal => 'حذف بيانات الحساب من الجهاز';

  @override
  String get profileSignOutWipeLocalDesc => 'تُحذف المكتبة والتقدم والإشارات والإعدادات المحلية. تبقى بياناتك في الحساب.';

  @override
  String get profileSignOutPendingTitle => 'تغييرات لم تُرفع بعد';

  @override
  String profileSignOutPendingMessage(int count) {
    return 'تعذّر رفع ${count} تغييرات قبل تسجيل الخروج. إن خرجت الآن ستبقى على هذا الجهاز فقط.';
  }

  @override
  String get profileSignOutAnyway => 'الخروج على أي حال';

  @override
  String get networkOffline => 'لا يوجد اتصال بالإنترنت';

  @override
  String get networkBack => 'عاد الاتصال';
}
