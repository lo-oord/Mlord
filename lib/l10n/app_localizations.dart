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

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريبًا'**
  String get comingSoon;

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

  /// No description provided for @mangaDetailsSoon.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر تفاصيل المانجا والفصول في مرحلة قادمة.'**
  String get mangaDetailsSoon;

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

  /// No description provided for @settingsWifiOnly.
  ///
  /// In ar, this message translates to:
  /// **'تحميل الصور عبر Wi-Fi فقط'**
  String get settingsWifiOnly;

  /// No description provided for @settingsWifiOnlyDescription.
  ///
  /// In ar, this message translates to:
  /// **'سيُطبَّق مع الميزات القادمة'**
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

  /// No description provided for @settingsNotificationsUpdates.
  ///
  /// In ar, this message translates to:
  /// **'تحديثات التطبيق'**
  String get settingsNotificationsUpdates;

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

  /// No description provided for @settingsAboutRate.
  ///
  /// In ar, this message translates to:
  /// **'تقييم التطبيق'**
  String get settingsAboutRate;

  /// No description provided for @settingsAboutContact.
  ///
  /// In ar, this message translates to:
  /// **'تواصل معنا'**
  String get settingsAboutContact;

  /// No description provided for @settingsAboutTerms.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والخصوصية'**
  String get settingsAboutTerms;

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
  String downloadsChapter(int number);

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
  /// **'متوقف'**
  String get downloadsStatusPaused;

  /// No description provided for @downloadsStatusCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتمل'**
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
}
