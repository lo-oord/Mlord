import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'Mlord'**
  String get appName;

  /// No description provided for @tabLatest.
  ///
  /// In ar, this message translates to:
  /// **'الأحدث'**
  String get tabLatest;

  /// No description provided for @tabExplore.
  ///
  /// In ar, this message translates to:
  /// **'استكشف'**
  String get tabExplore;

  /// No description provided for @tabLibrary.
  ///
  /// In ar, this message translates to:
  /// **'مكتبتي'**
  String get tabLibrary;

  /// No description provided for @tabSettings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get tabSettings;


  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @undo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get undo;

  /// No description provided for @latestChapters.
  ///
  /// In ar, this message translates to:
  /// **'أحدث الفصول'**
  String get latestChapters;

  /// No description provided for @readNow.
  ///
  /// In ar, this message translates to:
  /// **'اقرأ الآن'**
  String get readNow;

  /// No description provided for @addToLibrary.
  ///
  /// In ar, this message translates to:
  /// **'أضف إلى المكتبة'**
  String get addToLibrary;

  /// No description provided for @inLibrary.
  ///
  /// In ar, this message translates to:
  /// **'في المكتبة'**
  String get inLibrary;

  /// No description provided for @newBadge.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get newBadge;

  /// No description provided for @latestEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فصول جديدة'**
  String get latestEmptyTitle;

  /// No description provided for @latestEmptyDescription.
  ///
  /// In ar, this message translates to:
  /// **'عد قريبًا، ستظهر هنا الفصول الجديدة أولًا.'**
  String get latestEmptyDescription;

  /// No description provided for @latestErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الأحدث'**
  String get latestErrorTitle;

  /// No description provided for @latestErrorDescription.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.'**
  String get latestErrorDescription;


  /// No description provided for @chapterNumber.
  ///
  /// In ar, this message translates to:
  /// **'الفصل {number}'**
  String chapterNumber(String number);

  /// No description provided for @detailsStartReading.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ القراءة'**
  String get detailsStartReading;

  /// No description provided for @detailsInfoAuthor.
  ///
  /// In ar, this message translates to:
  /// **'المؤلف'**
  String get detailsInfoAuthor;

  /// No description provided for @detailsInfoArtist.
  ///
  /// In ar, this message translates to:
  /// **'الرسام'**
  String get detailsInfoArtist;

  /// No description provided for @detailsInfoPublisher.
  ///
  /// In ar, this message translates to:
  /// **'الناشر'**
  String get detailsInfoPublisher;

  /// No description provided for @detailsInfoYear.
  ///
  /// In ar, this message translates to:
  /// **'سنة الإصدار'**
  String get detailsInfoYear;

  /// No description provided for @detailsShowMore.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد'**
  String get detailsShowMore;

  /// No description provided for @detailsShowLess.
  ///
  /// In ar, this message translates to:
  /// **'عرض أقل'**
  String get detailsShowLess;

  /// No description provided for @detailsSort.
  ///
  /// In ar, this message translates to:
  /// **'ترتيب الفصول'**
  String get detailsSort;

  /// No description provided for @detailsDownloadAll.
  ///
  /// In ar, this message translates to:
  /// **'تحميل كل الفصول'**
  String get detailsDownloadAll;

  /// No description provided for @detailsErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل التفاصيل'**
  String get detailsErrorTitle;

  /// No description provided for @detailsErrorDescription.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.'**
  String get detailsErrorDescription;

  /// No description provided for @detailsBack.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get detailsBack;

  /// No description provided for @detailsShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get detailsShare;

  /// No description provided for @detailsContinueReading.
  ///
  /// In ar, this message translates to:
  /// **'تابع القراءة - الفصل {chapter}'**
  String detailsContinueReading(String chapter);

  /// No description provided for @detailsChaptersCount.
  ///
  /// In ar, this message translates to:
  /// **'الفصول ({count})'**
  String detailsChaptersCount(int count);

  /// No description provided for @detailsDownloadChapter.
  ///
  /// In ar, this message translates to:
  /// **'تحميل الفصل {chapter}'**
  String detailsDownloadChapter(String chapter);

  /// No description provided for @statusOngoing.
  ///
  /// In ar, this message translates to:
  /// **'مستمرة'**
  String get statusOngoing;

  /// No description provided for @statusCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتملة'**
  String get statusCompleted;

  /// No description provided for @statusHiatus.
  ///
  /// In ar, this message translates to:
  /// **'متوقفة'**
  String get statusHiatus;

  /// No description provided for @mangaWord.
  ///
  /// In ar, this message translates to:
  /// **'مانغا'**
  String get mangaWord;

  /// No description provided for @exploreRandom.
  ///
  /// In ar, this message translates to:
  /// **'مانجا عشوائية'**
  String get exploreRandom;

  /// No description provided for @exploreSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن مانجا...'**
  String get exploreSearchHint;

  /// No description provided for @exploreSuggestions.
  ///
  /// In ar, this message translates to:
  /// **'مقترحات'**
  String get exploreSuggestions;

  /// No description provided for @exploreResults.
  ///
  /// In ar, this message translates to:
  /// **'نتائج البحث'**
  String get exploreResults;

  /// No description provided for @exploreNoResultsTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد نتائج'**
  String get exploreNoResultsTitle;

  /// No description provided for @exploreNoResultsDescription.
  ///
  /// In ar, this message translates to:
  /// **'جرّب كلمة أخرى أو غيّر خيارات التصفية.'**
  String get exploreNoResultsDescription;

  /// No description provided for @exploreErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل المانجا'**
  String get exploreErrorTitle;

  /// No description provided for @filterTitle.
  ///
  /// In ar, this message translates to:
  /// **'التصفية'**
  String get filterTitle;

  /// No description provided for @filterGenres.
  ///
  /// In ar, this message translates to:
  /// **'الأنواع'**
  String get filterGenres;

  /// No description provided for @filterStatus.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get filterStatus;

  /// No description provided for @filterYear.
  ///
  /// In ar, this message translates to:
  /// **'سنة الإصدار'**
  String get filterYear;

  /// No description provided for @filterSort.
  ///
  /// In ar, this message translates to:
  /// **'الترتيب'**
  String get filterSort;

  /// No description provided for @filterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get filterAll;

  /// No description provided for @filterApply.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق'**
  String get filterApply;

  /// No description provided for @filterReset.
  ///
  /// In ar, this message translates to:
  /// **'إعادة ضبط'**
  String get filterReset;

  /// No description provided for @sortRating.
  ///
  /// In ar, this message translates to:
  /// **'الأعلى تقييمًا'**
  String get sortRating;

  /// No description provided for @sortNewest.
  ///
  /// In ar, this message translates to:
  /// **'الأحدث'**
  String get sortNewest;

  /// No description provided for @sortTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get sortTitle;

  /// No description provided for @librarySectionReading.
  ///
  /// In ar, this message translates to:
  /// **'أقرأه حاليًا'**
  String get librarySectionReading;

  /// No description provided for @librarySectionLater.
  ///
  /// In ar, this message translates to:
  /// **'لاحقًا'**
  String get librarySectionLater;

  /// No description provided for @librarySectionCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتمل'**
  String get librarySectionCompleted;

  /// No description provided for @librarySectionPlanned.
  ///
  /// In ar, this message translates to:
  /// **'سأقرأه قريبًا'**
  String get librarySectionPlanned;

  /// No description provided for @librarySearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث في مكتبتك'**
  String get librarySearchHint;

  /// No description provided for @librarySort.
  ///
  /// In ar, this message translates to:
  /// **'ترتيب المكتبة'**
  String get librarySort;

  /// No description provided for @sortAdded.
  ///
  /// In ar, this message translates to:
  /// **'الأحدث إضافة'**
  String get sortAdded;

  /// No description provided for @sortLastRead.
  ///
  /// In ar, this message translates to:
  /// **'آخر قراءة'**
  String get sortLastRead;

  /// No description provided for @libraryEmptyTitleReading.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد ما تقرأه الآن'**
  String get libraryEmptyTitleReading;

  /// No description provided for @libraryEmptyDescriptionReading.
  ///
  /// In ar, this message translates to:
  /// **'أضف مانجا تتابعها لتظهر هنا.'**
  String get libraryEmptyDescriptionReading;

  /// No description provided for @libraryEmptyTitleLater.
  ///
  /// In ar, this message translates to:
  /// **'قائمة لاحقًا فارغة'**
  String get libraryEmptyTitleLater;

  /// No description provided for @libraryEmptyDescriptionLater.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الأعمال التي تريد قراءتها لاحقًا.'**
  String get libraryEmptyDescriptionLater;

  /// No description provided for @libraryEmptyTitleCompleted.
  ///
  /// In ar, this message translates to:
  /// **'لم تكمل أي عمل بعد'**
  String get libraryEmptyTitleCompleted;

  /// No description provided for @libraryEmptyDescriptionCompleted.
  ///
  /// In ar, this message translates to:
  /// **'الأعمال التي تكملها ستظهر هنا.'**
  String get libraryEmptyDescriptionCompleted;

  /// No description provided for @libraryEmptyTitlePlanned.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أعمال قادمة'**
  String get libraryEmptyTitlePlanned;

  /// No description provided for @libraryEmptyDescriptionPlanned.
  ///
  /// In ar, this message translates to:
  /// **'أضف مانجا تنوي قراءتها قريبًا.'**
  String get libraryEmptyDescriptionPlanned;

  /// No description provided for @libraryRemoved.
  ///
  /// In ar, this message translates to:
  /// **'أُزيلت من المكتبة'**
  String get libraryRemoved;

  /// No description provided for @menuAddToLibrary.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى المكتبة'**
  String get menuAddToLibrary;

  /// No description provided for @menuRemoveFromLibrary.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من المكتبة'**
  String get menuRemoveFromLibrary;

  /// No description provided for @menuOpenDetails.
  ///
  /// In ar, this message translates to:
  /// **'فتح التفاصيل'**
  String get menuOpenDetails;

  /// No description provided for @menuReadLastChapter.
  ///
  /// In ar, this message translates to:
  /// **'قراءة آخر فصل'**
  String get menuReadLastChapter;

  /// No description provided for @menuShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get menuShare;

  /// No description provided for @menuMoveTo.
  ///
  /// In ar, this message translates to:
  /// **'نقل إلى قسم آخر'**
  String get menuMoveTo;

  /// No description provided for @menuMarkCompleted.
  ///
  /// In ar, this message translates to:
  /// **'تعليم كمقروءة بالكامل'**
  String get menuMarkCompleted;

  /// No description provided for @menuContinueReading.
  ///
  /// In ar, this message translates to:
  /// **'متابعة القراءة'**
  String get menuContinueReading;

  /// No description provided for @menuStartReading.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ القراءة'**
  String get menuStartReading;

  /// No description provided for @menuReread.
  ///
  /// In ar, this message translates to:
  /// **'إعادة القراءة'**
  String get menuReread;

  /// No description provided for @libraryLastRead.
  ///
  /// In ar, this message translates to:
  /// **'آخر قراءة: الفصل {chapter}'**
  String libraryLastRead(String chapter);

  /// No description provided for @libraryAddedTo.
  ///
  /// In ar, this message translates to:
  /// **'أُضيفت إلى {section}'**
  String libraryAddedTo(String section);

  /// No description provided for @timeJustNow.
  ///
  /// In ar, this message translates to:
  /// **'الآن'**
  String get timeJustNow;

  /// No description provided for @timeYesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get timeYesterday;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{قبل دقيقة} =2{قبل دقيقتين} few{قبل {count} دقائق} many{قبل {count} دقيقة} other{قبل {count} دقيقة}}'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{قبل ساعة} =2{قبل ساعتين} few{قبل {count} ساعات} many{قبل {count} ساعة} other{قبل {count} ساعة}}'**
  String timeHoursAgo(int count);

  /// No description provided for @timeDaysAgo.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{قبل يوم} =2{قبل يومين} few{قبل {count} أيام} many{قبل {count} يومًا} other{قبل {count} يوم}}'**
  String timeDaysAgo(int count);

  /// No description provided for @timeWeeksAgo.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{قبل أسبوع} =2{قبل أسبوعين} few{قبل {count} أسابيع} many{قبل {count} أسبوعًا} other{قبل {count} أسبوع}}'**
  String timeWeeksAgo(int count);

  /// No description provided for @timeMonthsAgo.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{قبل شهر} =2{قبل شهرين} few{قبل {count} أشهر} many{قبل {count} شهرًا} other{قبل {count} شهر}}'**
  String timeMonthsAgo(int count);

  /// No description provided for @timeYearsAgo.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{قبل سنة} =2{قبل سنتين} few{قبل {count} سنوات} many{قبل {count} سنة} other{قبل {count} سنة}}'**
  String timeYearsAgo(int count);

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In ar, this message translates to:
  /// **'المظهر والعرض'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionReader.
  ///
  /// In ar, this message translates to:
  /// **'القارئ'**
  String get settingsSectionReader;

  /// No description provided for @settingsSectionSources.
  ///
  /// In ar, this message translates to:
  /// **'المصادر'**
  String get settingsSectionSources;

  /// No description provided for @settingsSectionStorage.
  ///
  /// In ar, this message translates to:
  /// **'التنزيل والتخزين'**
  String get settingsSectionStorage;

  /// No description provided for @settingsSectionNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get settingsSectionNotifications;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In ar, this message translates to:
  /// **'حول'**
  String get settingsSectionAbout;

  /// No description provided for @settingsUsername.
  ///
  /// In ar, this message translates to:
  /// **'@lord'**
  String get settingsUsername;

  /// No description provided for @settingsDisplayName.
  ///
  /// In ar, this message translates to:
  /// **'Lord'**
  String get settingsDisplayName;

  /// No description provided for @settingsStatsReadingTime.
  ///
  /// In ar, this message translates to:
  /// **'وقت القراءة'**
  String get settingsStatsReadingTime;

  /// No description provided for @settingsStatsChapters.
  ///
  /// In ar, this message translates to:
  /// **'الفصول المقروءة'**
  String get settingsStatsChapters;

  /// No description provided for @settingsStatsStreak.
  ///
  /// In ar, this message translates to:
  /// **'أيام متتالية'**
  String get settingsStatsStreak;

  /// No description provided for @settingsNotificationsTooltip.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get settingsNotificationsTooltip;

  /// No description provided for @settingsLanguage.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageArabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get settingsLanguageArabic;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In ar, this message translates to:
  /// **'الإنجليزية'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsTheme.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get settingsTheme;

  /// No description provided for @settingsThemeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In ar, this message translates to:
  /// **'حسب النظام'**
  String get settingsThemeSystem;

  /// No description provided for @settingsAmoled.
  ///
  /// In ar, this message translates to:
  /// **'وضع Black (AMOLED)'**
  String get settingsAmoled;

  /// No description provided for @settingsAmoledBadge.
  ///
  /// In ar, this message translates to:
  /// **'موصى به'**
  String get settingsAmoledBadge;

  /// No description provided for @settingsAmoledDescription.
  ///
  /// In ar, this message translates to:
  /// **'خلفية سوداء حقيقية لشاشات AMOLED'**
  String get settingsAmoledDescription;

  /// No description provided for @settingsFontSize.
  ///
  /// In ar, this message translates to:
  /// **'حجم الخط'**
  String get settingsFontSize;

  /// No description provided for @settingsFontSmall.
  ///
  /// In ar, this message translates to:
  /// **'صغير'**
  String get settingsFontSmall;

  /// No description provided for @settingsFontMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسط'**
  String get settingsFontMedium;

  /// No description provided for @settingsFontLarge.
  ///
  /// In ar, this message translates to:
  /// **'كبير'**
  String get settingsFontLarge;

  /// No description provided for @settingsFontXLarge.
  ///
  /// In ar, this message translates to:
  /// **'كبير جدًا'**
  String get settingsFontXLarge;

  /// No description provided for @settingsFontPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة حجم الخط: قراءة ممتعة مع Mlord'**
  String get settingsFontPreview;

  /// No description provided for @settingsReaderSettings.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات القارئ'**
  String get settingsReaderSettings;

  /// No description provided for @settingsSourcesDescription.
  ///
  /// In ar, this message translates to:
  /// **'فعّل المصادر التي تريد القراءة منها أو أوقفها.'**
  String get settingsSourcesDescription;

  /// No description provided for @settingsSourcesEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد مصدر مفعّل'**
  String get settingsSourcesEmptyTitle;

  /// No description provided for @settingsSourcesEmptyDescription.
  ///
  /// In ar, this message translates to:
  /// **'فعّل مصدرًا لعرض المانجا في التطبيق.'**
  String get settingsSourcesEmptyDescription;

  /// No description provided for @sourceTeamXDescription.
  ///
  /// In ar, this message translates to:
  /// **'مانجا عربية من فريق Team X'**
  String get sourceTeamXDescription;

  /// No description provided for @detailsSortHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط مطولًا على عنوان الفصول لتغيير الترتيب'**
  String get detailsSortHint;

  /// No description provided for @sourcesAllOff.
  ///
  /// In ar, this message translates to:
  /// **'كل المصادر موقوفة. فعّل مصدرًا من الإعدادات.'**
  String get sourcesAllOff;

  /// No description provided for @settingsClearCache.
  ///
  /// In ar, this message translates to:
  /// **'مسح ذاكرة الصور المؤقتة'**
  String get settingsClearCache;

  /// No description provided for @settingsCacheSize.
  ///
  /// In ar, this message translates to:
  /// **'{size} ميجابايت'**
  String settingsCacheSize(String size);

  /// No description provided for @settingsClearCacheTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح الذاكرة المؤقتة؟'**
  String get settingsClearCacheTitle;

  /// No description provided for @settingsClearCacheMessage.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف الصور المحفوظة مؤقتًا، وستُحمَّل مرة أخرى عند الحاجة.'**
  String get settingsClearCacheMessage;

  /// No description provided for @settingsClear.
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get settingsClear;

  /// No description provided for @settingsCacheCleared.
  ///
  /// In ar, this message translates to:
  /// **'تم مسح الذاكرة المؤقتة'**
  String get settingsCacheCleared;

  /// No description provided for @settingsCacheLimit.
  ///
  /// In ar, this message translates to:
  /// **'الحد الأقصى للكاش'**
  String get settingsCacheLimit;

  /// No description provided for @settingsCacheLimitOption.
  ///
  /// In ar, this message translates to:
  /// **'{size}'**
  String settingsCacheLimitOption(String size);

  /// No description provided for @detailsTitleCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ الاسم'**
  String get detailsTitleCopied;

  /// No description provided for @settingsWifiOnly.
  ///
  /// In ar, this message translates to:
  /// **'تحميل الصور عبر Wi-Fi فقط'**
  String get settingsWifiOnly;

  /// No description provided for @settingsWifiOnlyDescription.
  ///
  /// In ar, this message translates to:
  /// **'لن يبدأ التنزيل على بيانات الجوال'**
  String get settingsWifiOnlyDescription;

  /// No description provided for @settingsDownloads.
  ///
  /// In ar, this message translates to:
  /// **'إدارة التحميلات'**
  String get settingsDownloads;

  /// No description provided for @settingsNotificationsEnable.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل الإشعارات'**
  String get settingsNotificationsEnable;

  /// No description provided for @settingsNotificationsChapters.
  ///
  /// In ar, this message translates to:
  /// **'فصول جديدة لأعمال مكتبتي'**
  String get settingsNotificationsChapters;


  /// No description provided for @settingsNotificationsNote.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات الفعلية ستُفعَّل في مرحلة لاحقة.'**
  String get settingsNotificationsNote;

  /// No description provided for @settingsVersion.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار {version}'**
  String settingsVersion(String version);




  /// No description provided for @settingsAboutFooter.
  ///
  /// In ar, this message translates to:
  /// **'Mlord • {version}'**
  String settingsAboutFooter(String version);

  /// No description provided for @notificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notificationsTitle;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تعليم الكل كمقروء'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsDeleteAll.
  ///
  /// In ar, this message translates to:
  /// **'حذف الكل'**
  String get notificationsDeleteAll;

  /// No description provided for @notificationsDeleteAllTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل الإشعارات؟'**
  String get notificationsDeleteAllTitle;

  /// No description provided for @notificationsDeleteAllMessage.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف كل الإشعارات ولا يمكن استعادتها.'**
  String get notificationsDeleteAllMessage;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyDescription.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر هنا إشعارات الفصول والتحديثات.'**
  String get notificationsEmptyDescription;

  /// No description provided for @notificationsToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get notificationsToday;

  /// No description provided for @notificationsYesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get notificationsYesterday;

  /// No description provided for @notificationsEarlier.
  ///
  /// In ar, this message translates to:
  /// **'سابقًا'**
  String get notificationsEarlier;

  /// No description provided for @notificationsMarkedAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تم تعليم الكل كمقروء'**
  String get notificationsMarkedAllRead;

  /// No description provided for @notificationsDeleted.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الإشعار'**
  String get notificationsDeleted;

  /// No description provided for @notificationNewChapterTitle.
  ///
  /// In ar, this message translates to:
  /// **'فصل جديد'**
  String get notificationNewChapterTitle;

  /// No description provided for @notificationAppUpdateTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث التطبيق'**
  String get notificationAppUpdateTitle;

  /// No description provided for @notificationSystemTitle.
  ///
  /// In ar, this message translates to:
  /// **'النظام'**
  String get notificationSystemTitle;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @downloadsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التنزيلات'**
  String get downloadsTitle;

  /// No description provided for @downloadsStorageSummary.
  ///
  /// In ar, this message translates to:
  /// **'{used} مستخدمة من التنزيلات • {free} متاحة'**
  String downloadsStorageSummary(String used, String free);

  /// No description provided for @downloadsTabActive.
  ///
  /// In ar, this message translates to:
  /// **'قيد التنزيل'**
  String get downloadsTabActive;

  /// No description provided for @downloadsTabCompleted.
  ///
  /// In ar, this message translates to:
  /// **'المكتملة'**
  String get downloadsTabCompleted;

  /// No description provided for @downloadsEmptyActiveTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد تنزيل في هذه اللحظة'**
  String get downloadsEmptyActiveTitle;

  /// No description provided for @downloadsEmptyActiveDescription.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر هنا الفصول التي تبدأ تنزيلها.'**
  String get downloadsEmptyActiveDescription;

  /// No description provided for @downloadsEmptyCompletedTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تنزيلات مكتملة'**
  String get downloadsEmptyCompletedTitle;

  /// No description provided for @downloadsEmptyCompletedDescription.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر هنا الفصول المكتملة.'**
  String get downloadsEmptyCompletedDescription;

  /// No description provided for @downloadsDeleteCompleted.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل المكتملة'**
  String get downloadsDeleteCompleted;

  /// No description provided for @downloadsDeleteCompletedTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف التنزيلات المكتملة؟'**
  String get downloadsDeleteCompletedTitle;

  /// No description provided for @downloadsDeleteCompletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف الفصول المكتملة من هذا الجهاز.'**
  String get downloadsDeleteCompletedMessage;

  /// No description provided for @downloadsCleared.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف التنزيلات المكتملة'**
  String get downloadsCleared;

  /// No description provided for @downloadsPause.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get downloadsPause;

  /// No description provided for @downloadsResume.
  ///
  /// In ar, this message translates to:
  /// **'استئناف'**
  String get downloadsResume;

  /// No description provided for @downloadsCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get downloadsCancel;

  /// No description provided for @downloadsChapter.
  ///
  /// In ar, this message translates to:
  /// **'الفصل {number}'**
  String downloadsChapter(String number);

  /// No description provided for @downloadsStatusPending.
  ///
  /// In ar, this message translates to:
  /// **'في الانتظار'**
  String get downloadsStatusPending;

  /// No description provided for @downloadsStatusDownloading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التنزيل'**
  String get downloadsStatusDownloading;

  /// No description provided for @downloadsStatusPaused.
  ///
  /// In ar, this message translates to:
  /// **'متوقف مؤقتًا'**
  String get downloadsStatusPaused;

  /// No description provided for @downloadsStatusCompleted.
  ///
  /// In ar, this message translates to:
  /// **'اكتمل'**
  String get downloadsStatusCompleted;

  /// No description provided for @downloadsStatusFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشل'**
  String get downloadsStatusFailed;

  /// No description provided for @sizeMb.
  ///
  /// In ar, this message translates to:
  /// **'{value} ميجابايت'**
  String sizeMb(String value);

  /// No description provided for @detailsSelectedCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} محدد'**
  String detailsSelectedCount(int count);

  /// No description provided for @detailsSelectAll.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل'**
  String get detailsSelectAll;

  /// No description provided for @detailsCloseSelection.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق التحديد'**
  String get detailsCloseSelection;

  /// No description provided for @detailsMarkRead.
  ///
  /// In ar, this message translates to:
  /// **'تعليم كمقروء'**
  String get detailsMarkRead;

  /// No description provided for @detailsMarkUnread.
  ///
  /// In ar, this message translates to:
  /// **'تعليم كغير مقروء'**
  String get detailsMarkUnread;

  /// No description provided for @detailsMarkUpTo.
  ///
  /// In ar, this message translates to:
  /// **'تعليم ما قبله كمقروء'**
  String get detailsMarkUpTo;

  /// No description provided for @detailsDownloadShort.
  ///
  /// In ar, this message translates to:
  /// **'تحميل'**
  String get detailsDownloadShort;

  /// No description provided for @detailsMarkedRead.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{تم تعليم فصل واحد كمقروء} =2{تم تعليم فصلين كمقروءة} few{تم تعليم {count} فصول كمقروءة} many{تم تعليم {count} فصلًا كمقروءة} other{تم تعليم {count} فصل كمقروء}}'**
  String detailsMarkedRead(int count);

  /// No description provided for @detailsMarkedUnread.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{تم تعليم فصل واحد كغير مقروء} =2{تم تعليم فصلين كغير مقروءة} few{تم تعليم {count} فصول كغير مقروءة} many{تم تعليم {count} فصلًا كغير مقروءة} other{تم تعليم {count} فصل كغير مقروء}}'**
  String detailsMarkedUnread(int count);

  /// No description provided for @sizeGb.
  ///
  /// In ar, this message translates to:
  /// **'{value} جيجابايت'**
  String sizeGb(String value);

  /// No description provided for @readerChaptersTitle.
  ///
  /// In ar, this message translates to:
  /// **'الفصول'**
  String get readerChaptersTitle;

  /// No description provided for @readerSettingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات القارئ'**
  String get readerSettingsTitle;

  /// No description provided for @readerMode.
  ///
  /// In ar, this message translates to:
  /// **'وضع القراءة'**
  String get readerMode;

  /// No description provided for @readerModeContinuous.
  ///
  /// In ar, this message translates to:
  /// **'متصل'**
  String get readerModeContinuous;

  /// No description provided for @readerModePaged.
  ///
  /// In ar, this message translates to:
  /// **'صفحة بصفحة'**
  String get readerModePaged;

  /// No description provided for @readerDirection.
  ///
  /// In ar, this message translates to:
  /// **'اتجاه الصفحات'**
  String get readerDirection;

  /// No description provided for @readerDirectionRtl.
  ///
  /// In ar, this message translates to:
  /// **'يمين إلى يسار'**
  String get readerDirectionRtl;

  /// No description provided for @readerDirectionLtr.
  ///
  /// In ar, this message translates to:
  /// **'يسار إلى يمين'**
  String get readerDirectionLtr;

  /// No description provided for @readerDirectionVertical.
  ///
  /// In ar, this message translates to:
  /// **'عمودي'**
  String get readerDirectionVertical;

  /// No description provided for @readerImageFit.
  ///
  /// In ar, this message translates to:
  /// **'ملاءمة الصورة'**
  String get readerImageFit;

  /// No description provided for @readerFitWidth.
  ///
  /// In ar, this message translates to:
  /// **'عرض الشاشة'**
  String get readerFitWidth;

  /// No description provided for @readerFitHeight.
  ///
  /// In ar, this message translates to:
  /// **'ارتفاع الشاشة'**
  String get readerFitHeight;

  /// No description provided for @readerFitOriginal.
  ///
  /// In ar, this message translates to:
  /// **'أصلي'**
  String get readerFitOriginal;

  /// No description provided for @readerBackground.
  ///
  /// In ar, this message translates to:
  /// **'لون الخلفية'**
  String get readerBackground;

  /// No description provided for @readerBackgroundBlack.
  ///
  /// In ar, this message translates to:
  /// **'أسود'**
  String get readerBackgroundBlack;

  /// No description provided for @readerBackgroundDark.
  ///
  /// In ar, this message translates to:
  /// **'رمادي داكن'**
  String get readerBackgroundDark;

  /// No description provided for @readerBackgroundWhite.
  ///
  /// In ar, this message translates to:
  /// **'أبيض'**
  String get readerBackgroundWhite;

  /// No description provided for @readerKeepAwake.
  ///
  /// In ar, this message translates to:
  /// **'إبقاء الشاشة مضاءة'**
  String get readerKeepAwake;

  /// No description provided for @readerVolumeKeys.
  ///
  /// In ar, this message translates to:
  /// **'التمرير بأزرار الصوت'**
  String get readerVolumeKeys;

  /// No description provided for @readerShowDivider.
  ///
  /// In ar, this message translates to:
  /// **'إظهار فاصل الفصل'**
  String get readerShowDivider;

  /// No description provided for @readerAutoHide.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء الواجهة تلقائيًا'**
  String get readerAutoHide;

  /// No description provided for @readerHideDelay.
  ///
  /// In ar, this message translates to:
  /// **'زمن إخفاء الواجهة'**
  String get readerHideDelay;

  /// No description provided for @readerHideDelayShort.
  ///
  /// In ar, this message translates to:
  /// **'قصير'**
  String get readerHideDelayShort;

  /// No description provided for @readerHideDelayNormal.
  ///
  /// In ar, this message translates to:
  /// **'متوسط'**
  String get readerHideDelayNormal;

  /// No description provided for @readerHideDelayLong.
  ///
  /// In ar, this message translates to:
  /// **'طويل'**
  String get readerHideDelayLong;

  /// No description provided for @readerPreviousChapter.
  ///
  /// In ar, this message translates to:
  /// **'الفصل السابق'**
  String get readerPreviousChapter;

  /// No description provided for @readerNextChapter.
  ///
  /// In ar, this message translates to:
  /// **'الفصل التالي'**
  String get readerNextChapter;

  /// No description provided for @readerEndTitle.
  ///
  /// In ar, this message translates to:
  /// **'وصلت لآخر فصل'**
  String get readerEndTitle;

  /// No description provided for @readerBackToDetails.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى التفاصيل'**
  String get readerBackToDetails;

  /// No description provided for @readerChapterError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الفصل'**
  String get readerChapterError;

  /// No description provided for @readerEmptyChapter.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد صفحات في هذا الفصل'**
  String get readerEmptyChapter;

  /// No description provided for @readerErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح القارئ'**
  String get readerErrorTitle;

  /// No description provided for @readerErrorDescription.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.'**
  String get readerErrorDescription;

  /// No description provided for @readerOpenChapters.
  ///
  /// In ar, this message translates to:
  /// **'قائمة الفصول'**
  String get readerOpenChapters;

  /// No description provided for @readerToggleMode.
  ///
  /// In ar, this message translates to:
  /// **'تبديل وضع القراءة'**
  String get readerToggleMode;

  /// No description provided for @readerPageProgress.
  ///
  /// In ar, this message translates to:
  /// **'{page} / {total}'**
  String readerPageProgress(int page, int total);

  /// No description provided for @readerProgressPercent.
  ///
  /// In ar, this message translates to:
  /// **'{percent}%'**
  String readerProgressPercent(int percent);

  /// No description provided for @downloadsStatusQueued.
  ///
  /// In ar, this message translates to:
  /// **'في الانتظار'**
  String get downloadsStatusQueued;

  /// No description provided for @downloadsStatusWaitingNetwork.
  ///
  /// In ar, this message translates to:
  /// **'في انتظار الشبكة'**
  String get downloadsStatusWaitingNetwork;

  /// No description provided for @downloadsStatusPartial.
  ///
  /// In ar, this message translates to:
  /// **'جزئي'**
  String get downloadsStatusPartial;

  /// No description provided for @downloadsStatusCanceled.
  ///
  /// In ar, this message translates to:
  /// **'ملغاة'**
  String get downloadsStatusCanceled;

  /// No description provided for @downloadsRetry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get downloadsRetry;

  /// No description provided for @downloadsOpenWork.
  ///
  /// In ar, this message translates to:
  /// **'فتح العمل'**
  String get downloadsOpenWork;

  /// No description provided for @downloadsMoveToFront.
  ///
  /// In ar, this message translates to:
  /// **'تقديم في الطابور'**
  String get downloadsMoveToFront;

  /// No description provided for @downloadsChaptersTotal.
  ///
  /// In ar, this message translates to:
  /// **'{count} فصول'**
  String downloadsChaptersTotal(int count);

  /// No description provided for @downloadsSpeed.
  ///
  /// In ar, this message translates to:
  /// **'{speed}/ث'**
  String downloadsSpeed(String speed);

  /// No description provided for @downloadsTimeLeft.
  ///
  /// In ar, this message translates to:
  /// **'يتبقى {time}'**
  String downloadsTimeLeft(String time);

  /// No description provided for @downloadsDoneOf.
  ///
  /// In ar, this message translates to:
  /// **'اكتمل {done} من {total}'**
  String downloadsDoneOf(int done, int total);

  /// No description provided for @downloadsNotifyRunning.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التنزيل'**
  String get downloadsNotifyRunning;

  /// No description provided for @downloadsNotifyComplete.
  ///
  /// In ar, this message translates to:
  /// **'اكتمل التنزيل'**
  String get downloadsNotifyComplete;

  /// No description provided for @downloadsNotifyFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إكمال التنزيل'**
  String get downloadsNotifyFailed;

  /// No description provided for @downloadsNoNetwork.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالشبكة'**
  String get downloadsNoNetwork;

  /// No description provided for @downloadsWaitingWifi.
  ///
  /// In ar, this message translates to:
  /// **'ينتظر شبكة Wi-Fi'**
  String get downloadsWaitingWifi;

  /// No description provided for @downloadsSkipped.
  ///
  /// In ar, this message translates to:
  /// **'استُبعدت {count} فصول منزّلة أو قيد التنزيل'**
  String downloadsSkipped(int count);

  /// No description provided for @downloadsAdded.
  ///
  /// In ar, this message translates to:
  /// **'أُضيفت {count} فصول للتنزيل'**
  String downloadsAdded(int count);

  /// No description provided for @downloadsBusy.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تجهيز التنزيل'**
  String get downloadsBusy;

  /// No description provided for @downloadsNoSpace.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مساحة كافية'**
  String get downloadsNoSpace;

  /// No description provided for @downloadsFailedSome.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تنزيل بعض الفصول'**
  String get downloadsFailedSome;

  /// No description provided for @downloadsDownload.
  ///
  /// In ar, this message translates to:
  /// **'تحميل'**
  String get downloadsDownload;

  /// No description provided for @downloadsDownloaded.
  ///
  /// In ar, this message translates to:
  /// **'منزّل'**
  String get downloadsDownloaded;

  /// No description provided for @downloadsDeleteChapterTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الفصل المنزّل؟'**
  String get downloadsDeleteChapterTitle;

  /// No description provided for @downloadsDeleteChapterMessage.
  ///
  /// In ar, this message translates to:
  /// **'سيُحذف هذا الفصل من الجهاز.'**
  String get downloadsDeleteChapterMessage;

  /// No description provided for @downloadsDeleteMangaTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل فصول هذا العمل؟'**
  String get downloadsDeleteMangaTitle;

  /// No description provided for @downloadsDeleteMangaMessage.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف كل الفصول المنزّلة لهذا العمل.'**
  String get downloadsDeleteMangaMessage;

  /// No description provided for @downloadsDeleted.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف التنزيل'**
  String get downloadsDeleted;

  /// No description provided for @downloadsDeleteAllDownloads.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل التنزيلات'**
  String get downloadsDeleteAllDownloads;

  /// No description provided for @downloadsDeleteAllTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل التنزيلات؟'**
  String get downloadsDeleteAllTitle;

  /// No description provided for @downloadsDeleteAllMessage.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف كل الفصول المنزّلة من الجهاز.'**
  String get downloadsDeleteAllMessage;

  /// No description provided for @downloadsTotalSize.
  ///
  /// In ar, this message translates to:
  /// **'الحجم الكلي'**
  String get downloadsTotalSize;

  /// No description provided for @downloadsConcurrent.
  ///
  /// In ar, this message translates to:
  /// **'التنزيلات المتزامنة'**
  String get downloadsConcurrent;

  /// No description provided for @downloadsNotifications.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات التنزيل'**
  String get downloadsNotifications;

  /// No description provided for @downloadsPermissions.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحيات'**
  String get downloadsPermissions;

  /// No description provided for @downloadsPermissionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل في الخلفية'**
  String get downloadsPermissionsTitle;

  /// No description provided for @downloadsPermissionsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اسمح بالإشعارات والعمل في الخلفية ليكمل التنزيل.'**
  String get downloadsPermissionsSubtitle;

  /// No description provided for @downloadsPermissionNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get downloadsPermissionNotifications;

  /// No description provided for @downloadsPermissionNotificationsBody.
  ///
  /// In ar, this message translates to:
  /// **'لعرض تقدم التنزيل في شريط الإشعارات.'**
  String get downloadsPermissionNotificationsBody;

  /// No description provided for @downloadsPermissionBattery.
  ///
  /// In ar, this message translates to:
  /// **'تعطيل تحسين البطارية'**
  String get downloadsPermissionBattery;

  /// No description provided for @downloadsPermissionBatteryBody.
  ///
  /// In ar, this message translates to:
  /// **'لمنع النظام من إيقاف التنزيل عند إغلاق التطبيق.'**
  String get downloadsPermissionBatteryBody;

  /// No description provided for @downloadsPermissionBackground.
  ///
  /// In ar, this message translates to:
  /// **'التشغيل التلقائي'**
  String get downloadsPermissionBackground;

  /// No description provided for @downloadsPermissionBackgroundBody.
  ///
  /// In ar, this message translates to:
  /// **'فعّل التشغيل التلقائي من إعدادات الشركة المصنّعة إن أمكن.'**
  String get downloadsPermissionBackgroundBody;

  /// No description provided for @downloadsPermissionGranted.
  ///
  /// In ar, this message translates to:
  /// **'ممنوحة'**
  String get downloadsPermissionGranted;

  /// No description provided for @downloadsPermissionDenied.
  ///
  /// In ar, this message translates to:
  /// **'غير ممنوحة'**
  String get downloadsPermissionDenied;

  /// No description provided for @downloadsPermissionAllow.
  ///
  /// In ar, this message translates to:
  /// **'السماح'**
  String get downloadsPermissionAllow;

  /// No description provided for @downloadsPermissionLater.
  ///
  /// In ar, this message translates to:
  /// **'لاحقًا'**
  String get downloadsPermissionLater;

  /// No description provided for @downloadsPermissionNote.
  ///
  /// In ar, this message translates to:
  /// **'تُخزَّن الصور في مساحة التطبيق الخاصة.'**
  String get downloadsPermissionNote;

  /// No description provided for @downloadsStorageTitle.
  ///
  /// In ar, this message translates to:
  /// **'التخزين'**
  String get downloadsStorageTitle;

  /// No description provided for @downloadsDeleteAll.
  ///
  /// In ar, this message translates to:
  /// **'حذف الكل'**
  String get downloadsDeleteAll;

  /// No description provided for @downloadsChapterNotDownloaded.
  ///
  /// In ar, this message translates to:
  /// **'الفصل غير منزّل'**
  String get downloadsChapterNotDownloaded;

  /// No description provided for @downloadsLibraryTab.
  ///
  /// In ar, this message translates to:
  /// **'المنزّلة'**
  String get downloadsLibraryTab;

  /// No description provided for @downloadsLibraryEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أعمال منزّلة'**
  String get downloadsLibraryEmptyTitle;

  /// No description provided for @downloadsLibraryEmptyDescription.
  ///
  /// In ar, this message translates to:
  /// **'نزّل فصولًا من صفحة العمل لتظهر هنا.'**
  String get downloadsLibraryEmptyDescription;

  /// No description provided for @downloadsBadge.
  ///
  /// In ar, this message translates to:
  /// **'{chapters} فصل • {size}'**
  String downloadsBadge(String chapters, String size);

  /// No description provided for @downloadsProgressPercent.
  ///
  /// In ar, this message translates to:
  /// **'{percent}%'**
  String downloadsProgressPercent(int percent);

  /// No description provided for @downloadsReadyOffline.
  ///
  /// In ar, this message translates to:
  /// **'متاح دون إنترنت'**
  String get downloadsReadyOffline;

  /// No description provided for @settingsDownloadsStorage.
  ///
  /// In ar, this message translates to:
  /// **'حجم التنزيلات'**
  String get settingsDownloadsStorage;

  /// No description provided for @downloadsDownloadAll.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل الفصول'**
  String get downloadsDownloadAll;

  /// No description provided for @downloadsDeleteSelected.
  ///
  /// In ar, this message translates to:
  /// **'حذف المنزّل'**
  String get downloadsDeleteSelected;

  /// No description provided for @downloadsSelectAll.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل'**
  String get downloadsSelectAll;

  /// No description provided for @downloadsOfflineUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'غير متاح في وضع المنزّل'**
  String get downloadsOfflineUnavailable;

  /// No description provided for @downloadsDeleteSelectedTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف {count} من الأعمال المنزّلة؟'**
  String downloadsDeleteSelectedTitle(int count);

  /// No description provided for @downloadsDeleteSelectedMessage.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف كل الفصول المنزّلة لهذه الأعمال، بما مجموعه {size}. لن تتأثر أعمال المكتبة أو التقدم أو الإشارات المرجعية.'**
  String downloadsDeleteSelectedMessage(String size);

  /// No description provided for @downloadsChaptersRange.
  ///
  /// In ar, this message translates to:
  /// **'الفصول {first}–{last}'**
  String downloadsChaptersRange(String first, String last);

  /// No description provided for @downloadsOfTotal.
  ///
  /// In ar, this message translates to:
  /// **'{done} من {total}'**
  String downloadsOfTotal(String done, String total);

  /// No description provided for @more.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get more;

  /// No description provided for @latestLoadMoreError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل المزيد - إعادة المحاولة'**
  String get latestLoadMoreError;

  /// No description provided for @latestEndReached.
  ///
  /// In ar, this message translates to:
  /// **'وصلت إلى نهاية القائمة'**
  String get latestEndReached;

  /// No description provided for @chaptersCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} فصل'**
  String chaptersCount(int count);

  /// No description provided for @detailsInfoSource.
  ///
  /// In ar, this message translates to:
  /// **'المصدر'**
  String get detailsInfoSource;

  /// No description provided for @sourcesActiveBadge.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get sourcesActiveBadge;

  /// No description provided for @sourcesCheck.
  ///
  /// In ar, this message translates to:
  /// **'فحص صحة المصادر'**
  String get sourcesCheck;

  /// No description provided for @sourcesChecking.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الفحص…'**
  String get sourcesChecking;

  /// No description provided for @sourcesHealthWorking.
  ///
  /// In ar, this message translates to:
  /// **'يعمل'**
  String get sourcesHealthWorking;

  /// No description provided for @sourcesHealthSlow.
  ///
  /// In ar, this message translates to:
  /// **'بطيء'**
  String get sourcesHealthSlow;

  /// No description provided for @sourcesHealthDown.
  ///
  /// In ar, this message translates to:
  /// **'معطّل'**
  String get sourcesHealthDown;

  /// No description provided for @sourcesHealthUnknown.
  ///
  /// In ar, this message translates to:
  /// **'غير معروف'**
  String get sourcesHealthUnknown;

  /// No description provided for @sourcesLatency.
  ///
  /// In ar, this message translates to:
  /// **'{ms} م.ث'**
  String sourcesLatency(int ms);

  /// No description provided for @sourcesSwitchTitle.
  ///
  /// In ar, this message translates to:
  /// **'تبديل المصدر؟'**
  String get sourcesSwitchTitle;

  /// No description provided for @sourcesSwitchMessage.
  ///
  /// In ar, this message translates to:
  /// **'سيتوقف تصفح المصدر الحالي، وتبقى مكتبتك وتنزيلاتك كما هي.'**
  String get sourcesSwitchMessage;

  /// No description provided for @sourcesSwitchConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تبديل'**
  String get sourcesSwitchConfirm;

  /// No description provided for @sourcesSwitchSlow.
  ///
  /// In ar, this message translates to:
  /// **'هذا المصدر بطيء الآن. هل تريد التبديل إليه؟'**
  String get sourcesSwitchSlow;

  /// No description provided for @sourcesSwitchDown.
  ///
  /// In ar, this message translates to:
  /// **'هذا المصدر لا يستجيب الآن. هل تريد التبديل إليه؟'**
  String get sourcesSwitchDown;

  /// No description provided for @sourcesActiveHint.
  ///
  /// In ar, this message translates to:
  /// **'مصدر واحد نشط في كل لحظة.'**
  String get sourcesActiveHint;

  /// No description provided for @latestSwitchSource.
  ///
  /// In ar, this message translates to:
  /// **'تبديل المصدر'**
  String get latestSwitchSource;

  /// No description provided for @exploreSwitchSource.
  ///
  /// In ar, this message translates to:
  /// **'تبديل المصدر'**
  String get exploreSwitchSource;

  /// No description provided for @sourcesFailuresHint.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الجلب عدة مرات. جرّب مصدرًا آخر من الإعدادات.'**
  String get sourcesFailuresHint;

  /// No description provided for @sourcesUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'هذا المصدر غير متاح الآن. مكتبتك وتنزيلاتك تعمل كما هي.'**
  String get sourcesUnavailable;

  /// No description provided for @downloadsNotifyProgress.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التنزيل • {done} من {total} • {percent}%'**
  String downloadsNotifyProgress(String done, String total, String percent);

  /// No description provided for @downloadsNotifyPause.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get downloadsNotifyPause;

  /// No description provided for @downloadsNotifyResume.
  ///
  /// In ar, this message translates to:
  /// **'استئناف'**
  String get downloadsNotifyResume;

  /// No description provided for @downloadsNotifyCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get downloadsNotifyCancel;

  /// No description provided for @downloadsNotifyChapter.
  ///
  /// In ar, this message translates to:
  /// **'الفصل {chapter}'**
  String downloadsNotifyChapter(String chapter);

  /// No description provided for @downloadsOptionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'خيارات التنزيل'**
  String get downloadsOptionsTitle;

  /// No description provided for @downloadsOptionAll.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل جميع الفصول غير المنزَّلة'**
  String get downloadsOptionAll;

  /// No description provided for @downloadsOptionUnread.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل جميع الفصول غير المقروءة'**
  String get downloadsOptionUnread;

  /// No description provided for @downloadsOptionRange.
  ///
  /// In ar, this message translates to:
  /// **'تحديد مدى'**
  String get downloadsOptionRange;

  /// No description provided for @downloadsRangeFrom.
  ///
  /// In ar, this message translates to:
  /// **'من الفصل'**
  String get downloadsRangeFrom;

  /// No description provided for @downloadsRangeTo.
  ///
  /// In ar, this message translates to:
  /// **'إلى الفصل'**
  String get downloadsRangeTo;

  /// No description provided for @downloadsRangeAvailable.
  ///
  /// In ar, this message translates to:
  /// **'المتاح: {from} – {to}'**
  String downloadsRangeAvailable(String from, String to);

  /// No description provided for @downloadsRangeCount.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تنزيل {count} فصل'**
  String downloadsRangeCount(String count);

  /// No description provided for @downloadsRangeStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ التنزيل'**
  String get downloadsRangeStart;

  /// No description provided for @downloadsRangeInvalid.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم فصل صحيحًا، من ≤ إلى وضمن النطاق المتاح'**
  String get downloadsRangeInvalid;

  /// No description provided for @downloadsExcluded.
  ///
  /// In ar, this message translates to:
  /// **'استُبعدت {count} فصول منزّلة بالفعل'**
  String downloadsExcluded(String count);

  /// No description provided for @downloadsConfirmMany.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تنزيل {count} فصل. هل تريد المتابعة؟'**
  String downloadsConfirmMany(String count);

  /// No description provided for @downloadsStart.
  ///
  /// In ar, this message translates to:
  /// **'بدأ التنزيل'**
  String get downloadsStart;

  /// No description provided for @downloadsView.
  ///
  /// In ar, this message translates to:
  /// **'عرض'**
  String get downloadsView;

  /// No description provided for @downloadsDeleteDownload.
  ///
  /// In ar, this message translates to:
  /// **'حذف التنزيل'**
  String get downloadsDeleteDownload;

  /// No description provided for @downloadsRetryHint.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة تحفظ الصور المكتملة'**
  String get downloadsRetryHint;

  /// No description provided for @downloadsPermissionNever.
  ///
  /// In ar, this message translates to:
  /// **'لا تذكرني'**
  String get downloadsPermissionNever;

  /// No description provided for @downloadsPermissionAlertHint.
  ///
  /// In ar, this message translates to:
  /// **'لن تظهر إشعارات التقدم بدون إذن الإشعارات.'**
  String get downloadsPermissionAlertHint;

  /// No description provided for @downloadsStatusRunning.
  ///
  /// In ar, this message translates to:
  /// **'قيد التنزيل'**
  String get downloadsStatusRunning;

  /// No description provided for @downloadsFailedReason.
  ///
  /// In ar, this message translates to:
  /// **'تعذر بدء التنزيل: {reason}'**
  String downloadsFailedReason(String reason);

  /// No description provided for @downloadsFailedNoProgress.
  ///
  /// In ar, this message translates to:
  /// **'فشل: لا يوجد تقدم منذ 30 ثانية'**
  String get downloadsFailedNoProgress;

  /// No description provided for @notificationsPermissionDeniedHint.
  String get notificationsPermissionDeniedHint;

  /// No description provided for @settingsNotificationsInterval.
  String get settingsNotificationsInterval;

  /// No description provided for @settingsNotificationsInterval20.
  String get settingsNotificationsInterval20;

  /// No description provided for @settingsNotificationsInterval60.
  String get settingsNotificationsInterval60;

  /// No description provided for @settingsNotificationsInterval180.
  String get settingsNotificationsInterval180;

  /// No description provided for @downloadsPermissionOemNote.
  String get downloadsPermissionOemNote;

  /// No description provided for @notifChannelName.
  String get notifChannelName;

  /// No description provided for @notifChannelDescription.
  String get notifChannelDescription;

  String notifSingleChapter(String number);

  String notifTwoChapters(String first, String second);

  String notifChapterRange(String from, String to);

  String notifManyChapters(String count);

  String notifSummaryWorks(String count);

  String notifMoreWorks(String count);

  String shareWorkText(String title);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );

  String get accountGuestTitle;

  String get accountGuestSubtitle;

  String get authSignIn;

  String get authSignUp;

  String get authContinueGuest;

  String get authEmail;

  String get authPassword;

  String get authConfirmPassword;

  String get authShowPassword;

  String get authHidePassword;

  String get authForgotPassword;

  String get authContinueGoogle;

  String get authLoginTitle;

  String get authLoginSubtitle;

  String get authNoAccount;

  String get authHaveAccount;

  String get authSignUpTitle;

  String get authSignUpSubtitle;

  String get authDisplayName;

  String get authUsername;

  String get authUsernameHint;

  String get authEmailInvalid;

  String get authPasswordMin;

  String get authPasswordWeak;

  String get authPasswordMedium;

  String get authPasswordStrong;

  String get authPasswordStrengthLabel;

  String get authPasswordMismatch;

  String get authDisplayNameRequired;

  String get authDisplayNameTooLong;

  String get usernameInvalidEmpty;

  String get usernameInvalidTooShort;

  String get usernameInvalidTooLong;

  String get usernameInvalidChars;

  String get usernameInvalidDots;

  String get usernameInvalidReserved;

  String get usernameChecking;

  String get usernameAvailable;

  String get usernameTaken;

  String get usernameCheckFailed;

  String get usernameSuggestionsTitle;

  String get authTermsPrefix;

  String get authTermsLink;

  String get authAgeConfirm;

  String get authTermsRequired;

  String get authAgeRequired;

  String get authVerifyTitle;

  String get authVerifySubtitle;

  String get authVerifyInstruction;

  String get authVerifyContinue;

  String get authVerifyNotYet;

  String get authResend;

  String authResendIn(String seconds);

  String get authResendSent;

  String get authChangeEmailBack;

  String get authForgotTitle;

  String get authForgotSubtitle;

  String get authSendLink;

  String get authResetSent;

  String get authResetPasswordTitle;

  String get authResetPasswordSubtitle;

  String get authSavePassword;

  String get authPasswordUpdated;

  String get authLoginFailed;

  String get authSignUpFailed;

  String get authErrorInvalidCredentials;

  String get authErrorEmailNotConfirmed;

  String get authErrorRateLimited;

  String get authErrorNetwork;

  String get authErrorEmailTaken;

  String get authErrorWeakPassword;

  String get authErrorSamePassword;

  String get authErrorWrongPassword;

  String get authErrorGoogleUnavailable;

  String get authErrorCancelled;

  String get authErrorUnavailable;

  String get authErrorTooManyAttempts;

  String authLockedCountdown(String seconds);

  String get authErrorEmailInvalid;

  String get authErrorUnknown;

  String get authErrorLastIdentity;

  String get authErrorDeleteFailed;

  String get authErrorSignInRequired;

  String get authNext;

  String get authPasswordReqLength;

  String get authPasswordReqNumber;

  String get authPasswordMatch;

  String authEmailSuggestion(String email);

  String get authGoogleNotConfigured;

  String get authErrorGoogleConfig;

  String get authErrorGoogleInUse;

  String get authErrorReauthRequired;

  String get authCompleteTitle;

  String get authCompleteSubtitle;

  String get authCompleteSubmit;

  String get authCompleteFailed;

  String get welcomeTagline;

  String get welcomeSkip;

  String get authBirthDate;

  String get authBirthDateHint;

  String get authBirthDateRequired;

  String get authBirthDateInvalid;

  String get authBirthDateUnderage;

  String get authCountry;

  String get authCountrySearch;

  String get authCountryClear;

  String get authNoResults;

  String get authGender;

  String get authPasswordReqLetter;

  String get authDisplayNameMin;

  String get guestLibraryTitle;

  String get guestLibraryLater;

  String get profileBirthDate;

  String get profileEditBirthDate;

  String get profileSecurity;

  String get profileCompletionTitle;

  String get profileCompletionAction;

  String get profileCompletionHide;

  String get appLockTitle;

  String get appLockDescription;

  String get appLockUnlockTitle;

  String get appLockUnlockAction;

  String get appLockUnavailable;

  String get appLockEnabled;

  String get appLockDisabled;

  String get onboardingTitle;

  String get onboardingSubtitle;

  String get onboardingPhoto;

  String get onboardingGenres;

  String get onboardingBio;

  String get onboardingSkip;

  String get onboardingDone;

  String get profileTitle;

  String get profileEditAvatar;

  String get profileRemoveAvatar;

  String get profilePresetAvatars;

  String get profileUploadPhoto;

  String get profilePhotoUploading;

  String get profilePhotoUpdated;

  String get profilePhotoFailed;

  String get profilePhotoPermission;

  String get profilePhotoPickerFailed;

  String get profileInfoSection;

  String get profileAccountSection;

  String get profileConnectionsSection;

  String get profileDangerSection;

  String get profileBioHint;

  String get profileGenres;

  String get profileCountry;

  String get profileGender;

  String get profileGenderMale;

  String get profileGenderFemale;

  String get profileGenderOther;

  String get profileGenderUnset;

  String get profileEmail;

  String get profileEmailVerified;

  String get profileEmailUnverified;

  String profileJoined(String date);

  String get profileChangeEmail;

  String get profileChangeEmailSubtitle;

  String get profileNewEmail;

  String get profileChangeEmailSent;

  String get profileChangePassword;

  String get profileCurrentPassword;

  String get profileNewPassword;

  String get profileChangePasswordDone;

  String profileUsernameNextChange(String date);

  String get profileUsernameChanged;

  String get profileProfileUpdated;

  String get profileEditDisplayName;

  String get profileEditBio;

  String get profileEditGenres;

  String get profileEditCountry;

  String get profileEditGender;

  String get profileSave;

  String get profileLinkGoogle;

  String get profileUnlinkGoogle;

  String get profileGoogleLinked;

  String get profileGoogleNotLinked;

  String get profileLinkGoogleSuccess;

  String get profileLinkGoogleFailed;

  String get profileUnlinkGoogleSuccess;

  String get profileUnlinkGoogleTitle;

  String get profileUnlinkGoogleMessage;

  String get profileEmailPassword;

  String get profileSignOut;

  String get profileSignOutTitle;

  String get profileSignOutMessage;

  String get profileDeleteAccount;

  String get profileDeleteWarningTitle;

  String get profileDeleteWarningMessage;

  String get profileDeleteContinue;

  String get profileDeleteConfirmTitle;

  String profileDeleteConfirmMessage(String handle);

  String get profileDeleteButton;

  String get profileDeleteDone;

  String get aboutTerms;

  String get aboutPrivacy;

  String get legalTermsTitle;

  String get legalPrivacyTitle;

  String legalLastUpdated(String date);

  String get legalTermsBody;

  String get legalPrivacyBody;

  String get genreAction;

  String get genreAdventure;

  String get genreComedy;

  String get genreDrama;

  String get genreFantasy;

  String get genreHorror;

  String get genreMystery;

  String get genreRomance;

  String get genreSciFi;

  String get genreSliceOfLife;

  String get genreSports;

  String get genreThriller;

  String get authOr;

  String get settingsSectionSync;

  String get syncSwitchTitle;

  String get syncSwitchSubtitle;

  String get syncStatusTitle;

  String get syncStatusDisabled;

  String get syncStatusNeedsRelogin;

  String get syncStatusSyncing;

  String get syncStatusOffline;

  String syncStatusPending(int count);

  String get syncStatusNever;

  String get syncStatusJustNow;

  String get syncStatusMinuteOne;

  String get syncStatusMinuteTwo;

  String syncStatusMinutes(int count);

  String get syncStatusHourOne;

  String get syncStatusHourTwo;

  String syncStatusHours(int count);

  String get syncStatusDayOne;

  String get syncStatusDayTwo;

  String syncStatusDays(int count);

  String get syncNow;

  String get syncResync;

  String get syncResyncSubtitle;

  String get syncResyncTitle;

  String get syncResyncMessage;

  String get syncResyncConfirm;

  String get syncEnableBacklogTitle;

  String syncEnableBacklogMessage(int count);

  String get syncUploadNow;

  String get syncUploadLater;

  String get syncToastFirstSuccess;

  String get syncToastNeedsRelogin;

  String get syncConflictTitle;

  String get syncConflictMessage;

  String get syncConflictDifferentTitle;

  String get syncConflictDifferentMessage;

  String get syncChoiceMerge;

  String get syncChoiceMergeDesc;

  String get syncChoiceAccountOnly;

  String get syncChoiceAccountOnlyDesc;

  String get syncChoiceDeviceOnly;

  String get syncChoiceDeviceOnlyDesc;

  String get syncChoiceRemoveLocal;

  String get syncChoiceRemoveLocalDesc;

  String get syncConfirmAccountOnlyTitle;

  String get syncConfirmAccountOnlyMessage;

  String get syncConfirmAccountOnlyConfirm;

  String get syncConfirmDeviceOnlyTitle;

  String get syncConfirmDeviceOnlyMessage;

  String get syncConfirmDeviceOnlyConfirm;

  String get syncDefaultBadge;

  String get syncFooter;

  String get syncExportTitle;

  String get syncExportSubtitle;

  String get syncExportShareText;

  String get syncExportFailed;

  String get profileSignOutChooseMessage;

  String get profileSignOutKeepLocal;

  String get profileSignOutKeepLocalDesc;

  String get profileSignOutWipeLocal;

  String get profileSignOutWipeLocalDesc;

  String get profileSignOutPendingTitle;

  String profileSignOutPendingMessage(int count);

  String get profileSignOutAnyway;

  String get networkOffline;

  String get networkBack;
}
