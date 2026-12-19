// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mlord';

  @override
  String get tabLatest => 'Latest';

  @override
  String get tabExplore => 'Explore';

  @override
  String get tabLibrary => 'Library';

  @override
  String get tabSettings => 'Settings';


  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get undo => 'Undo';

  @override
  String get latestChapters => 'Latest chapters';

  @override
  String get readNow => 'Read now';

  @override
  String get addToLibrary => 'Add to library';

  @override
  String get inLibrary => 'In library';

  @override
  String get newBadge => 'New';

  @override
  String get latestEmptyTitle => 'No new chapters';

  @override
  String get latestEmptyDescription =>
      'Check back later. New chapters appear here first.';

  @override
  String get latestErrorTitle => 'Could not load the latest';

  @override
  String get latestErrorDescription => 'Check your connection and try again.';


  @override
  String chapterNumber(String number) {
    return 'Chapter $number';
  }

  @override
  String get detailsStartReading => 'Start reading';

  @override
  String get detailsInfoAuthor => 'Author';

  @override
  String get detailsInfoArtist => 'Artist';

  @override
  String get detailsInfoPublisher => 'Publisher';

  @override
  String get detailsInfoYear => 'Release year';

  @override
  String get detailsShowMore => 'Show more';

  @override
  String get detailsShowLess => 'Show less';

  @override
  String get detailsSort => 'Sort chapters';

  @override
  String get detailsDownloadAll => 'Download all chapters';

  @override
  String get detailsErrorTitle => 'Could not load details';

  @override
  String get detailsErrorDescription => 'Check your connection and try again.';

  @override
  String get detailsBack => 'Back';

  @override
  String get detailsShare => 'Share';

  @override
  String detailsContinueReading(String chapter) {
    return 'Continue - Chapter $chapter';
  }

  @override
  String detailsChaptersCount(int count) {
    return 'Chapters ($count)';
  }

  @override
  String detailsDownloadChapter(String chapter) {
    return 'Download chapter $chapter';
  }

  @override
  String get statusOngoing => 'Ongoing';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusHiatus => 'Hiatus';

  @override
  String get mangaWord => 'Manga';

  @override
  String get exploreRandom => 'Random manga';

  @override
  String get exploreSearchHint => 'Search for manga...';

  @override
  String get exploreSuggestions => 'Suggestions';

  @override
  String get exploreResults => 'Search results';

  @override
  String get exploreNoResultsTitle => 'No results';

  @override
  String get exploreNoResultsDescription =>
      'Try another word or change the filters.';

  @override
  String get exploreErrorTitle => 'Could not load manga';

  @override
  String get filterTitle => 'Filters';

  @override
  String get filterGenres => 'Genres';

  @override
  String get filterStatus => 'Status';

  @override
  String get filterYear => 'Release year';

  @override
  String get filterSort => 'Sort';

  @override
  String get filterAll => 'All';

  @override
  String get filterApply => 'Apply';

  @override
  String get filterReset => 'Reset';

  @override
  String get sortRating => 'Top rated';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortTitle => 'Name';

  @override
  String get librarySectionReading => 'Reading';

  @override
  String get librarySectionLater => 'Later';

  @override
  String get librarySectionCompleted => 'Completed';

  @override
  String get librarySectionPlanned => 'Plan to read';

  @override
  String get librarySearchHint => 'Search your library';

  @override
  String get librarySort => 'Library order';

  @override
  String get sortAdded => 'Recently added';

  @override
  String get sortLastRead => 'Last read';

  @override
  String get libraryEmptyTitleReading => 'Nothing in progress';

  @override
  String get libraryEmptyDescriptionReading =>
      'Add a manga you follow to see it here.';

  @override
  String get libraryEmptyTitleLater => 'Later list is empty';

  @override
  String get libraryEmptyDescriptionLater =>
      'Save works you want to read later.';

  @override
  String get libraryEmptyTitleCompleted => 'Nothing completed yet';

  @override
  String get libraryEmptyDescriptionCompleted =>
      'Works you finish appear here.';

  @override
  String get libraryEmptyTitlePlanned => 'No planned works';

  @override
  String get libraryEmptyDescriptionPlanned =>
      'Add manga you plan to read soon.';

  @override
  String get libraryRemoved => 'Removed from library';

  @override
  String get menuAddToLibrary => 'Add to library';

  @override
  String get menuRemoveFromLibrary => 'Remove from library';

  @override
  String get menuOpenDetails => 'Open details';

  @override
  String get menuReadLastChapter => 'Read latest chapter';

  @override
  String get menuShare => 'Share';

  @override
  String get menuMoveTo => 'Move to another section';

  @override
  String get menuMarkCompleted => 'Mark as fully read';

  @override
  String get menuContinueReading => 'Continue reading';

  @override
  String get menuStartReading => 'Start reading';

  @override
  String get menuReread => 'Read again';

  @override
  String libraryLastRead(String chapter) {
    return 'Last read: Chapter $chapter';
  }

  @override
  String libraryAddedTo(String section) {
    return 'Added to $section';
  }

  @override
  String get timeJustNow => 'Just now';

  @override
  String get timeYesterday => 'Yesterday';

  @override
  String timeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String timeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String timeWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks ago',
      one: '1 week ago',
    );
    return '$_temp0';
  }

  @override
  String timeMonthsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months ago',
      one: '1 month ago',
    );
    return '$_temp0';
  }

  @override
  String timeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get settingsSectionAppearance => 'Appearance and display';

  @override
  String get settingsSectionReader => 'Reader';

  @override
  String get settingsSectionSources => 'Sources';

  @override
  String get settingsSectionStorage => 'Downloads and storage';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsUsername => '@lord';

  @override
  String get settingsDisplayName => 'Lord';

  @override
  String get settingsStatsReadingTime => 'Reading time';

  @override
  String get settingsStatsChapters => 'Chapters read';

  @override
  String get settingsStatsStreak => 'Day streak';

  @override
  String get settingsNotificationsTooltip => 'Notifications';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageArabic => 'Arabic';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsAmoled => 'Black mode (AMOLED)';

  @override
  String get settingsAmoledBadge => 'Recommended';

  @override
  String get settingsAmoledDescription =>
      'True black background for AMOLED screens';

  @override
  String get settingsFontSize => 'Text size';

  @override
  String get settingsFontSmall => 'Small';

  @override
  String get settingsFontMedium => 'Medium';

  @override
  String get settingsFontLarge => 'Large';

  @override
  String get settingsFontXLarge => 'Extra large';

  @override
  String get settingsFontPreview =>
      'Text size preview: enjoy reading with Mlord';

  @override
  String get settingsReaderSettings => 'Reader settings';

  @override
  String get settingsSourcesDescription =>
      'Turn on the sources you want to read from.';

  @override
  String get settingsSourcesEmptyTitle => 'No source is on';

  @override
  String get settingsSourcesEmptyDescription =>
      'Turn on a source to load manga in the app.';

  @override
  String get sourceTeamXDescription => 'Arabic manga from Team X';

  @override
  String get detailsSortHint =>
      'Long press the chapters title to change the order';

  @override
  String get sourcesAllOff => 'All sources are off. Turn one on in settings.';

  @override
  String get settingsClearCache => 'Clear image cache';

  @override
  String settingsCacheSize(String size) {
    return '$size MB';
  }

  @override
  String get settingsClearCacheTitle => 'Clear the cache?';

  @override
  String get settingsClearCacheMessage =>
      'Cached images are deleted and downloaded again when needed.';

  @override
  String get settingsClear => 'Clear';

  @override
  String get settingsCacheCleared => 'Cache cleared';

  @override
  String get settingsCacheLimit => 'Cache size limit';

  @override
  String settingsCacheLimitOption(String size) {
    return '$size';
  }

  @override
  String get detailsTitleCopied => 'Title copied';

  @override
  String get settingsWifiOnly => 'Download images on Wi-Fi only';

  @override
  String get settingsWifiOnlyDescription =>
      'Downloads wait for Wi-Fi instead of using mobile data';

  @override
  String get settingsDownloads => 'Manage downloads';

  @override
  String get settingsNotificationsEnable => 'Enable notifications';

  @override
  String get settingsNotificationsChapters => 'New chapters in my library';


  @override
  String get settingsNotificationsNote =>
      'Your library is checked in the background. The system may delay a check to save battery.';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }




  @override
  String settingsAboutFooter(String version) {
    return 'Mlord • $version';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get notificationsDeleteAll => 'Delete all';

  @override
  String get notificationsDeleteAllTitle => 'Delete all notifications?';

  @override
  String get notificationsDeleteAllMessage =>
      'All notifications are deleted and cannot be restored.';

  @override
  String get notificationsEmptyTitle => 'No notifications';

  @override
  String get notificationsEmptyDescription =>
      'Chapter and update notifications appear here.';

  @override
  String get notificationsToday => 'Today';

  @override
  String get notificationsYesterday => 'Yesterday';

  @override
  String get notificationsEarlier => 'Earlier';

  @override
  String get notificationsMarkedAllRead => 'All marked as read';

  @override
  String get notificationsDeleted => 'Notification deleted';

  @override
  String get notificationNewChapterTitle => 'New chapter';

  @override
  String get notificationAppUpdateTitle => 'App update';

  @override
  String get notificationSystemTitle => 'System';

  @override
  String get delete => 'Delete';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String downloadsStorageSummary(String used, String free) {
    return '$used used by downloads • $free free';
  }

  @override
  String get downloadsTabActive => 'Downloading';

  @override
  String get downloadsTabCompleted => 'Completed';

  @override
  String get downloadsEmptyActiveTitle => 'Nothing downloading right now';

  @override
  String get downloadsEmptyActiveDescription =>
      'Chapters you start downloading appear here.';

  @override
  String get downloadsEmptyCompletedTitle => 'No completed downloads';

  @override
  String get downloadsEmptyCompletedDescription =>
      'Finished chapters appear here.';

  @override
  String get downloadsDeleteCompleted => 'Delete all completed';

  @override
  String get downloadsDeleteCompletedTitle => 'Delete completed downloads?';

  @override
  String get downloadsDeleteCompletedMessage =>
      'Completed chapters are deleted from this device.';

  @override
  String get downloadsCleared => 'Completed downloads deleted';

  @override
  String get downloadsPause => 'Pause';

  @override
  String get downloadsResume => 'Resume';

  @override
  String get downloadsCancel => 'Cancel';

  @override
  String downloadsChapter(String number) {
    return 'Chapter $number';
  }

  @override
  String get downloadsStatusPending => 'Queued';

  @override
  String get downloadsStatusDownloading => 'Downloading';

  @override
  String get downloadsStatusPaused => 'Paused';

  @override
  String get downloadsStatusCompleted => 'Completed';

  @override
  String get downloadsStatusFailed => 'Failed';

  @override
  String sizeMb(String value) {
    return '$value MB';
  }

  @override
  String detailsSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get detailsSelectAll => 'Select all';

  @override
  String get detailsCloseSelection => 'Close selection';

  @override
  String get detailsMarkRead => 'Mark as read';

  @override
  String get detailsMarkUnread => 'Mark as unread';

  @override
  String get detailsMarkUpTo => 'Mark earlier as read';

  @override
  String get detailsDownloadShort => 'Download';

  @override
  String detailsMarkedRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Marked $count chapters as read',
      one: 'Marked 1 chapter as read',
    );
    return '$_temp0';
  }

  @override
  String detailsMarkedUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Marked $count chapters as unread',
      one: 'Marked 1 chapter as unread',
    );
    return '$_temp0';
  }

  @override
  String sizeGb(String value) {
    return '$value GB';
  }

  @override
  String get readerChaptersTitle => 'Chapters';

  @override
  String get readerSettingsTitle => 'Reader settings';

  @override
  String get readerMode => 'Reading mode';

  @override
  String get readerModeContinuous => 'Continuous';

  @override
  String get readerModePaged => 'Page by page';

  @override
  String get readerDirection => 'Page direction';

  @override
  String get readerDirectionRtl => 'Right to left';

  @override
  String get readerDirectionLtr => 'Left to right';

  @override
  String get readerDirectionVertical => 'Vertical';

  @override
  String get readerImageFit => 'Image fit';

  @override
  String get readerFitWidth => 'Screen width';

  @override
  String get readerFitHeight => 'Screen height';

  @override
  String get readerFitOriginal => 'Original';

  @override
  String get readerBackground => 'Background color';

  @override
  String get readerBackgroundBlack => 'Black';

  @override
  String get readerBackgroundDark => 'Dark gray';

  @override
  String get readerBackgroundWhite => 'White';

  @override
  String get readerKeepAwake => 'Keep the screen on';

  @override
  String get readerVolumeKeys => 'Scroll with volume buttons';

  @override
  String get readerShowDivider => 'Show the chapter divider';

  @override
  String get readerAutoHide => 'Hide the bars automatically';

  @override
  String get readerHideDelay => 'Bar hide delay';

  @override
  String get readerHideDelayShort => 'Short';

  @override
  String get readerHideDelayNormal => 'Medium';

  @override
  String get readerHideDelayLong => 'Long';

  @override
  String get readerPreviousChapter => 'Previous chapter';

  @override
  String get readerNextChapter => 'Next chapter';

  @override
  String get readerEndTitle => 'You reached the last chapter';

  @override
  String get readerBackToDetails => 'Back to details';

  @override
  String get readerChapterError => 'Could not load the chapter';

  @override
  String get readerEmptyChapter => 'This chapter has no pages';

  @override
  String get readerErrorTitle => 'Could not open the reader';

  @override
  String get readerErrorDescription => 'Check your connection and try again.';

  @override
  String get readerOpenChapters => 'Chapter list';

  @override
  String get readerToggleMode => 'Switch reading mode';

  @override
  String readerPageProgress(int page, int total) {
    return '$page / $total';
  }

  @override
  String readerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get downloadsStatusQueued => 'Queued';

  @override
  String get downloadsStatusWaitingNetwork => 'Waiting for network';

  @override
  String get downloadsStatusPartial => 'Partial';

  @override
  String get downloadsStatusCanceled => 'Canceled';

  @override
  String get downloadsRetry => 'Retry';

  @override
  String get downloadsOpenWork => 'Open work';

  @override
  String get downloadsMoveToFront => 'Move to front';

  @override
  String downloadsChaptersTotal(int count) {
    return '$count chapters';
  }

  @override
  String downloadsSpeed(String speed) {
    return '$speed/s';
  }

  @override
  String downloadsTimeLeft(String time) {
    return '$time left';
  }

  @override
  String downloadsDoneOf(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get downloadsNotifyRunning => 'Downloading';

  @override
  String get downloadsNotifyComplete => 'Download complete';

  @override
  String get downloadsNotifyFailed => 'Download did not finish';

  @override
  String get downloadsNoNetwork => 'No network connection';

  @override
  String get downloadsWaitingWifi => 'Waiting for Wi-Fi';

  @override
  String downloadsSkipped(int count) {
    return '$count chapters were skipped: already saved or queued';
  }

  @override
  String downloadsAdded(int count) {
    return '$count chapters added to the queue';
  }

  @override
  String get downloadsBusy => 'Preparing the download';

  @override
  String get downloadsNoSpace => 'Not enough space';

  @override
  String get downloadsFailedSome => 'Some chapters could not be queued';

  @override
  String get downloadsDownload => 'Download';

  @override
  String get downloadsDownloaded => 'Downloaded';

  @override
  String get downloadsDeleteChapterTitle => 'Delete this chapter?';

  @override
  String get downloadsDeleteChapterMessage =>
      'This chapter will be removed from this device.';

  @override
  String get downloadsDeleteMangaTitle => 'Delete every chapter of this work?';

  @override
  String get downloadsDeleteMangaMessage =>
      'All saved chapters of this work will be removed.';

  @override
  String get downloadsDeleted => 'Download deleted';

  @override
  String get downloadsDeleteAllDownloads => 'Delete all downloads';

  @override
  String get downloadsDeleteAllTitle => 'Delete all downloads?';

  @override
  String get downloadsDeleteAllMessage =>
      'Every saved chapter will be removed from this device.';

  @override
  String get downloadsTotalSize => 'Total size';

  @override
  String get downloadsConcurrent => 'Parallel downloads';

  @override
  String get downloadsNotifications => 'Download notifications';

  @override
  String get downloadsPermissions => 'Permissions';

  @override
  String get downloadsPermissionsTitle => 'Notifications and background work';

  @override
  String get downloadsPermissionsSubtitle =>
      'Allow notifications and background work so downloads finish and new chapters arrive.';

  @override
  String get downloadsPermissionNotifications => 'Notifications';

  @override
  String get downloadsPermissionNotificationsBody =>
      'To show download progress in the notification bar.';

  @override
  String get downloadsPermissionBattery => 'Turn off battery optimization';

  @override
  String get downloadsPermissionBatteryBody =>
      'So the system does not stop downloads when the app closes.';

  @override
  String get downloadsPermissionBackground => 'Auto start';

  @override
  String get downloadsPermissionBackgroundBody =>
      'Turn on auto start in your phone maker settings when possible.';

  @override
  String get downloadsPermissionGranted => 'Allowed';

  @override
  String get downloadsPermissionDenied => 'Not allowed';

  @override
  String get downloadsPermissionAllow => 'Allow';

  @override
  String get downloadsPermissionLater => 'Later';

  @override
  String get downloadsPermissionNote =>
      'Images are saved in the private app space.';

  @override
  String get downloadsStorageTitle => 'Storage';

  @override
  String get downloadsDeleteAll => 'Delete all';

  @override
  String get downloadsChapterNotDownloaded => 'Chapter is not downloaded';

  @override
  String get downloadsLibraryTab => 'Saved';

  @override
  String get downloadsLibraryEmptyTitle => 'No saved works';

  @override
  String get downloadsLibraryEmptyDescription =>
      'Download chapters from a work page to see them here.';

  @override
  String downloadsBadge(String chapters, String size) {
    return '$chapters chapters • $size';
  }

  @override
  String downloadsProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get downloadsReadyOffline => 'Ready offline';

  @override
  String get settingsDownloadsStorage => 'Downloads size';

  @override
  String get downloadsDownloadAll => 'Download chapters';

  @override
  String get downloadsDeleteSelected => 'Delete saved';

  @override
  String get downloadsSelectAll => 'Select all';

  @override
  String get downloadsOfflineUnavailable => 'Not available in saved mode';

  @override
  String downloadsDeleteSelectedTitle(int count) {
    return 'Delete $count downloaded works?';
  }

  @override
  String downloadsDeleteSelectedMessage(String size) {
    return 'All downloaded chapters of these works will be removed, freeing $size. Library works, progress and bookmarks are not affected.';
  }

  @override
  String downloadsChaptersRange(String first, String last) {
    return 'Chapters $first–$last';
  }

  @override
  String downloadsOfTotal(String done, String total) {
    return '$done of $total';
  }

  @override
  String get more => 'More';

  @override
  String get latestLoadMoreError => 'Could not load more - retry';

  @override
  String get latestEndReached => 'You reached the end of the list';

  @override
  String chaptersCount(int count) {
    return '$count chapters';
  }

  @override
  String get detailsInfoSource => 'Source';

  @override
  String get sourcesActiveBadge => 'Active';

  @override
  String get sourcesCheck => 'Check source health';

  @override
  String get sourcesChecking => 'Checking…';

  @override
  String get sourcesHealthWorking => 'Working';

  @override
  String get sourcesHealthSlow => 'Slow';

  @override
  String get sourcesHealthDown => 'Down';

  @override
  String get sourcesHealthUnknown => 'Unknown';

  @override
  String sourcesLatency(int ms) {
    return '$ms ms';
  }

  @override
  String get sourcesSwitchTitle => 'Switch source?';

  @override
  String get sourcesSwitchMessage =>
      'Browsing switches to the new source. Your library and downloads stay as they are.';

  @override
  String get sourcesSwitchConfirm => 'Switch';

  @override
  String get sourcesSwitchSlow => 'This source is slow now. Switch to it?';

  @override
  String get sourcesSwitchDown =>
      'This source is not responding now. Switch to it?';

  @override
  String get sourcesActiveHint => 'One active source at a time.';

  @override
  String get latestSwitchSource => 'Switch source';

  @override
  String get exploreSwitchSource => 'Switch source';

  @override
  String get sourcesFailuresHint =>
      'Fetch failed several times. Try another source in Settings.';

  @override
  String get sourcesUnavailable =>
      'This source is unavailable now. Your library and downloads still work.';

  @override
  String downloadsNotifyProgress(String done, String total, String percent) {
    return 'Downloading • $done of $total • $percent%';
  }

  @override
  String get downloadsNotifyPause => 'Pause';

  @override
  String get downloadsNotifyResume => 'Resume';

  @override
  String get downloadsNotifyCancel => 'Cancel';

  @override
  String downloadsNotifyChapter(String chapter) {
    return 'Chapter $chapter';
  }

  @override
  String get downloadsOptionsTitle => 'Download options';

  @override
  String get downloadsOptionAll => 'Download all chapters not saved';

  @override
  String get downloadsOptionUnread => 'Download all unread chapters';

  @override
  String get downloadsOptionRange => 'Choose a range';

  @override
  String get downloadsRangeFrom => 'From chapter';

  @override
  String get downloadsRangeTo => 'To chapter';

  @override
  String downloadsRangeAvailable(String from, String to) {
    return 'Available: $from – $to';
  }

  @override
  String downloadsRangeCount(String count) {
    return '$count chapters will be downloaded';
  }

  @override
  String get downloadsRangeStart => 'Start download';

  @override
  String get downloadsRangeInvalid =>
      'Enter a valid chapter from ≤ to inside the range';

  @override
  String downloadsExcluded(String count) {
    return '$count chapters were already downloaded';
  }

  @override
  String downloadsConfirmMany(String count) {
    return '$count chapters will be downloaded. Continue?';
  }

  @override
  String get downloadsStart => 'Download started';

  @override
  String get downloadsView => 'View';

  @override
  String get downloadsDeleteDownload => 'Delete download';

  @override
  String get downloadsRetryHint => 'Retry keeps the pages already saved';

  @override
  String get downloadsPermissionNever => 'Do not ask again';

  @override
  String get downloadsPermissionAlertHint =>
      'Progress notifications need notification permission.';

  @override
  String get downloadsStatusRunning => 'Downloading';

  @override
  String downloadsFailedReason(String reason) {
    return 'Download could not start: $reason';
  }

  @override
  String get downloadsFailedNoProgress => 'Failed: no progress for 30 seconds';
  @override
  String get notificationsPermissionDeniedHint =>
      'Notification permission was not granted, so notifications stay off.';

  @override
  String get settingsNotificationsInterval => 'Check frequency';

  @override
  String get settingsNotificationsInterval20 => 'Every 20 minutes';

  @override
  String get settingsNotificationsInterval60 => 'Every hour';

  @override
  String get settingsNotificationsInterval180 => 'Every 3 hours';

  @override
  String get downloadsPermissionOemNote =>
      'On some phones (Xiaomi, Huawei, Oppo, Vivo, Samsung), turn off battery optimization and allow auto-start for Mlord so notifications arrive on time.';

  @override
  String get notifChannelName => 'New chapters';

  @override
  String get notifChannelDescription =>
      'Alerts when a work in your library gets a new chapter.';

  @override
  String notifSingleChapter(String number) {
    return 'Chapter $number is available now 🎉🎉';
  }

  @override
  String notifTwoChapters(String first, String second) {
    return 'Chapters $first and $second are available now 🎉🎉';
  }

  @override
  String notifChapterRange(String from, String to) {
    return 'Chapters $from–$to are available now 🎉🎉';
  }

  @override
  String notifManyChapters(String count) {
    return '$count new chapters are available now 🎉🎉';
  }

  @override
  String notifSummaryWorks(String count) {
    return '$count works have new chapters';
  }

  @override
  String notifMoreWorks(String count) {
    return 'and $count more works';
  }

  @override
  String shareWorkText(String title) {
    return 'Read $title on Mlord';
  }

  @override
  String get accountGuestTitle => 'Sign in to save your account';

  @override
  String get accountGuestSubtitle => 'Create an account to keep your profile on any device.';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authSignUp => 'Create account';

  @override
  String get authContinueGuest => 'Continue as guest';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authContinueGoogle => 'Continue with Google';

  @override
  String get authLoginTitle => 'Welcome back';

  @override
  String get authLoginSubtitle => 'Sign in to continue to your account.';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authHaveAccount => 'Already have an account?';

  @override
  String get authSignUpTitle => 'Create your account';

  @override
  String get authSignUpSubtitle => 'One step and your Mlord journey starts.';

  @override
  String get authDisplayName => 'Display name';

  @override
  String get authUsername => 'Username';

  @override
  String get authUsernameHint => '3–20 characters: letters, numbers, _ or .';

  @override
  String get authEmailInvalid => 'Enter a valid email address.';

  @override
  String get authPasswordMin => 'Password must be at least 8 characters.';

  @override
  String get authPasswordWeak => 'Weak';

  @override
  String get authPasswordMedium => 'Medium';

  @override
  String get authPasswordStrong => 'Strong';

  @override
  String get authPasswordStrengthLabel => 'Password strength';

  @override
  String get authPasswordMismatch => 'Passwords do not match.';

  @override
  String get authDisplayNameRequired => 'Enter a display name.';

  @override
  String get authDisplayNameTooLong => 'Display name is too long.';

  @override
  String get usernameInvalidEmpty => 'Enter a username.';

  @override
  String get usernameInvalidTooShort => 'Username is too short (at least 3 characters).';

  @override
  String get usernameInvalidTooLong => 'Username is too long (20 characters max).';

  @override
  String get usernameInvalidChars => 'Use lowercase English letters, numbers, _ and . only.';

  @override
  String get usernameInvalidDots => 'A username cannot start or end with a dot, or contain two dots in a row.';

  @override
  String get usernameInvalidReserved => 'This username is reserved. Choose another.';

  @override
  String get usernameChecking => 'Checking...';

  @override
  String get usernameAvailable => 'Username is available';

  @override
  String get usernameTaken => 'Username is taken';

  @override
  String get usernameCheckFailed => 'Could not check. Try again.';

  @override
  String get usernameSuggestionsTitle => 'Available suggestions';

  @override
  String get authTermsPrefix => 'I agree to the ';

  @override
  String get authTermsLink => 'Terms and Privacy Policy';

  @override
  String get authAgeConfirm => 'I confirm that I am 13 years old or older.';

  @override
  String get authTermsRequired => 'You must accept the Terms and Privacy Policy.';

  @override
  String get authAgeRequired => 'You must confirm your age (13 or older).';

  @override
  String get authVerifyTitle => 'Confirm your email';

  @override
  String get authVerifySubtitle => 'We sent a confirmation link to';

  @override
  String get authVerifyInstruction => 'Open the link in your email to confirm. This screen advances automatically.';

  @override
  String get authVerifyContinue => 'I confirmed my email';

  @override
  String get authVerifyNotYet => 'Email is not confirmed yet. Open the link in your email, then try again.';

  @override
  String get authResend => 'Resend';

  @override
  String authResendIn(String seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get authResendSent => 'If the email needs confirmation, we sent a new link.';

  @override
  String get authChangeEmailBack => 'Change email / back';

  @override
  String get authForgotTitle => 'Reset your password';

  @override
  String get authForgotSubtitle => 'Enter your email and we will send a reset link.';

  @override
  String get authSendLink => 'Send link';

  @override
  String get authResetSent => 'If this email is registered, a reset link will arrive.';

  @override
  String get authResetPasswordTitle => 'New password';

  @override
  String get authResetPasswordSubtitle => 'Choose a strong password for your account.';

  @override
  String get authSavePassword => 'Save password';

  @override
  String get authPasswordUpdated => 'Password updated.';

  @override
  String get authLoginFailed => 'Could not sign in.';

  @override
  String get authSignUpFailed => 'Could not create the account.';

  @override
  String get authErrorInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get authErrorEmailNotConfirmed => 'Confirm your email first.';

  @override
  String get authErrorRateLimited => 'Too many attempts. Wait a moment and try again.';

  @override
  String get authErrorNetwork => 'Check your internet connection and try again.';

  @override
  String get authErrorEmailTaken => 'This email is already in use.';

  @override
  String get authErrorWeakPassword => 'Password is too weak. Use at least 8 characters with a stronger mix.';

  @override
  String get authErrorSamePassword => 'The new password must be different.';

  @override
  String get authErrorWrongPassword => 'Current password is incorrect.';

  @override
  String get authErrorGoogleUnavailable => 'Google sign-in is not available right now.';

  @override
  String get authErrorCancelled => 'The action was cancelled.';

  @override
  String get authErrorUnavailable => 'Sign-in is not available right now. Try later.';

  @override
  String get authErrorTooManyAttempts => 'Too many attempts. Wait a minute and try again.';

  @override
  String authLockedCountdown(String seconds) {
    return 'Wait ${seconds}s';
  }

  @override
  String get authErrorEmailInvalid => 'The email address is invalid.';

  @override
  String get authErrorUnknown => 'Something went wrong. Try again.';

  @override
  String get authErrorLastIdentity => 'You cannot unlink Google because it is your only sign-in method.';

  @override
  String get authErrorDeleteFailed => 'Could not delete the account. Try again.';

  @override
  String get authErrorSignInRequired => 'Sign in first.';

  @override
  String get authNext => 'Next';

  @override
  String get authPasswordReqLength => '8+ characters';

  @override
  String get authPasswordReqNumber => 'Number';

  @override
  String get authPasswordMatch => 'Passwords match';

  @override
  String authEmailSuggestion(String email) {
    return 'Did you mean $email?';
  }

  @override
  String get authGoogleNotConfigured => 'Google sign-in is not set up.';

  @override
  String get authErrorGoogleConfig => 'Google sign-in is not set up correctly.';

  @override
  String get authErrorGoogleInUse => 'This Google account is already linked to another account.';

  @override
  String get authErrorReauthRequired => 'Sign in again, then try.';

  @override
  String get authCompleteTitle => 'Complete your profile';

  @override
  String get authCompleteSubtitle => 'Choose a username and display name to finish your Google account.';

  @override
  String get authCompleteSubmit => 'Finish';

  @override
  String get authCompleteFailed => 'Could not save the profile.';

  @override
  String get welcomeTagline => 'Read, follow and keep your library on any device.';

  @override
  String get welcomeSkip => 'Continue as guest';

  @override
  String get authBirthDate => 'Birth date';

  @override
  String get authBirthDateHint => 'Select date';

  @override
  String get authBirthDateRequired => 'Enter your birth date.';

  @override
  String get authBirthDateInvalid => 'Enter a valid birth date.';

  @override
  String get authBirthDateUnderage => 'You must be 13 or older.';

  @override
  String get authCountry => 'Country (optional)';

  @override
  String get authCountrySearch => 'Search for a country';

  @override
  String get authCountryClear => 'Clear';

  @override
  String get authNoResults => 'No results';

  @override
  String get authGender => 'Gender (optional)';

  @override
  String get authPasswordReqLetter => 'Letter';

  @override
  String get authDisplayNameMin => 'Display name must be 2–30 characters.';

  @override
  String get guestLibraryTitle => 'Sign in to use your library';

  @override
  String get guestLibraryLater => 'Later';

  @override
  String get profileBirthDate => 'Birth date';

  @override
  String get profileEditBirthDate => 'Edit birth date';

  @override
  String get profileSecurity => 'Account security';

  @override
  String get profileCompletionTitle => 'Add a photo or a short bio to your profile';

  @override
  String get profileCompletionAction => 'Complete profile';

  @override
  String get profileCompletionHide => 'Hide';

  @override
  String get appLockTitle => 'App lock';

  @override
  String get appLockDescription => 'Use fingerprint or face when opening the app';

  @override
  String get appLockUnlockTitle => 'App is locked';

  @override
  String get appLockUnlockAction => 'Unlock';

  @override
  String get appLockUnavailable => 'Biometric unlock is not available on this device.';

  @override
  String get appLockEnabled => 'App lock enabled.';

  @override
  String get appLockDisabled => 'App lock disabled.';

  @override
  String get onboardingTitle => 'Tell us about you';

  @override
  String get onboardingSubtitle => 'An optional step. Skip it now and edit it later.';

  @override
  String get onboardingPhoto => 'Profile photo';

  @override
  String get onboardingGenres => 'Favorite genres';

  @override
  String get onboardingBio => 'Bio';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingDone => 'Start reading';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileEditAvatar => 'Change photo';

  @override
  String get profileRemoveAvatar => 'Remove photo';

  @override
  String get profilePresetAvatars => 'Preset avatar';

  @override
  String get profileUploadPhoto => 'Upload from gallery';

  @override
  String get profilePhotoUploading => 'Uploading photo...';

  @override
  String get profilePhotoUpdated => 'Photo updated.';

  @override
  String get profilePhotoFailed => 'Could not update the photo.';

  @override
  String get profilePhotoPermission => 'Photo access is needed.';

  @override
  String get profilePhotoPickerFailed => 'Could not open the gallery.';

  @override
  String get profileInfoSection => 'Basic info';

  @override
  String get profileAccountSection => 'Account and security';

  @override
  String get profileConnectionsSection => 'Linked accounts';

  @override
  String get profileDangerSection => 'Danger zone';

  @override
  String get profileBioHint => 'Write a short bio (160 characters max)';

  @override
  String get profileGenres => 'Favorite genres';

  @override
  String get profileCountry => 'Country (optional)';

  @override
  String get profileGender => 'Gender (optional)';

  @override
  String get profileGenderMale => 'Male';

  @override
  String get profileGenderFemale => 'Female';

  @override
  String get profileGenderOther => 'Other';

  @override
  String get profileGenderUnset => 'Not specified';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileEmailVerified => 'Verified';

  @override
  String get profileEmailUnverified => 'Unverified';

  @override
  String profileJoined(String date) {
    return 'Member since ${date}';
  }

  @override
  String get profileChangeEmail => 'Change email';

  @override
  String get profileChangeEmailSubtitle => 'We will send a confirmation link to the new email.';

  @override
  String get profileNewEmail => 'New email';

  @override
  String get profileChangeEmailSent => 'We sent a confirmation link to your new email.';

  @override
  String get profileChangePassword => 'Change password';

  @override
  String get profileCurrentPassword => 'Current password';

  @override
  String get profileNewPassword => 'New password';

  @override
  String get profileChangePasswordDone => 'Password changed.';

  @override
  String profileUsernameNextChange(String date) {
    return 'You can change it again after ${date}';
  }

  @override
  String get profileUsernameChanged => 'Username changed.';

  @override
  String get profileProfileUpdated => 'Changes saved.';

  @override
  String get profileEditDisplayName => 'Edit display name';

  @override
  String get profileEditBio => 'Edit bio';

  @override
  String get profileEditGenres => 'Choose genres';

  @override
  String get profileEditCountry => 'Country';

  @override
  String get profileEditGender => 'Gender';

  @override
  String get profileSave => 'Save';

  @override
  String get profileLinkGoogle => 'Link Google';

  @override
  String get profileUnlinkGoogle => 'Unlink Google';

  @override
  String get profileGoogleLinked => 'Google account linked';

  @override
  String get profileGoogleNotLinked => 'Not linked';

  @override
  String get profileLinkGoogleSuccess => 'Google account linked.';

  @override
  String get profileLinkGoogleFailed => 'Could not link the Google account.';

  @override
  String get profileUnlinkGoogleSuccess => 'Google account unlinked.';

  @override
  String get profileUnlinkGoogleTitle => 'Unlink Google?';

  @override
  String get profileUnlinkGoogleMessage => 'You will no longer be able to sign in with Google.';

  @override
  String get profileEmailPassword => 'Email and password';

  @override
  String get profileSignOut => 'Sign out';

  @override
  String get profileSignOutTitle => 'Sign out?';

  @override
  String get profileSignOutMessage => 'Your library and downloads stay on this device.';

  @override
  String get profileDeleteAccount => 'Delete account';

  @override
  String get profileDeleteWarningTitle => 'Delete account permanently?';

  @override
  String get profileDeleteWarningMessage => 'Your profile, photo and email will be deleted permanently. Local library and downloads stay.';

  @override
  String get profileDeleteContinue => 'Continue';

  @override
  String get profileDeleteConfirmTitle => 'Confirm deletion';

  @override
  String profileDeleteConfirmMessage(String handle) {
    return 'Type ${handle} to confirm.';
  }

  @override
  String get profileDeleteButton => 'Delete permanently';

  @override
  String get profileDeleteDone => 'Account deleted.';

  @override
  String get aboutTerms => 'Terms and conditions';

  @override
  String get aboutPrivacy => 'Privacy policy';

  @override
  String get legalTermsTitle => 'Terms and conditions';

  @override
  String get legalPrivacyTitle => 'Privacy policy';

  @override
  String legalLastUpdated(String date) {
    return 'Last updated: ${date}';
  }

  @override
  String get legalTermsBody => 'By using Mlord you agree to these terms.\n\n1. Age: you must be at least 13 years old to create an account or use account features.\n\n2. Account: you are responsible for keeping your password private and for all activity on your account. A username is unique, must follow fair-use rules, and must not impersonate others.\n\n3. Content: manga is shown from external sources. You are responsible for using the app in line with local laws and the rights of creators.\n\n4. Changes and suspension: we may update these terms or suspend an account that breaks them, with notice where possible. You can delete your account at any time from the profile screen.\n\n5. Service: some features may pause for maintenance or for reasons outside our control. The app is provided as is, without warranties.\n\n6. Contact: for questions about these terms, contact us through the details on the app page.';

  @override
  String get legalPrivacyBody => 'We protect your privacy. This policy explains what we collect and how we use it.\n\nData we collect: your email, username and display name, profile photo or avatar, bio, favorite genres, country and gender if you enter them, plus the time you accepted the terms and confirmed your age.\n\nAccount data sync: when you are signed in and turn on "Sync my data", we upload to Firebase a copy of your library (visible manga facts and category), reading progress, read chapters, bookmarks, reading history, daily reading stats, and display and reader settings only. We do not upload downloads, temporary files, device paths, notification settings, or the selected reading source. Every row is tied to your account and Firebase security rules stop any other user from reading it.\n\nService we use: Firebase handles sign-in and stores your profile, photo and sync data. Your sign-in session is kept encrypted on your device.\n\nUse: we use the data only to run your account, show your profile and sync your library across your devices. We do not sell your data or share it for ads.\n\nRetention and deletion: you can edit your data or export a JSON copy of it from the profile screen. When you delete your account, your files and cloud sync data are deleted immediately and the app returns to guest mode while the local copy stays until you remove it. When you sign out, you choose to keep local data or remove account data from the device.\n\nSecurity and age: access rules prevent other people from reading your profile or sync data. Accounts are for people aged 13 or older.\n\nContact: for privacy questions, contact us through the details on the app page.';

  @override
  String get genreAction => 'Action';

  @override
  String get genreAdventure => 'Adventure';

  @override
  String get genreComedy => 'Comedy';

  @override
  String get genreDrama => 'Drama';

  @override
  String get genreFantasy => 'Fantasy';

  @override
  String get genreHorror => 'Horror';

  @override
  String get genreMystery => 'Mystery';

  @override
  String get genreRomance => 'Romance';

  @override
  String get genreSciFi => 'Sci-Fi';

  @override
  String get genreSliceOfLife => 'Slice of Life';

  @override
  String get genreSports => 'Sports';

  @override
  String get genreThriller => 'Thriller';

  @override
  String get authOr => 'or';

  @override
  String get settingsSectionSync => 'Data sync';

  @override
  String get syncSwitchTitle => 'Sync my data';

  @override
  String get syncSwitchSubtitle => 'Library, progress, bookmarks and settings';

  @override
  String get syncStatusTitle => 'Sync status';

  @override
  String get syncStatusDisabled => 'Sync is off';

  @override
  String get syncStatusNeedsRelogin => 'Sign in again to keep syncing';

  @override
  String get syncStatusSyncing => 'Syncing…';

  @override
  String get syncStatusOffline => 'Offline — changes will upload later';

  @override
  String syncStatusPending(int count) {
    return 'Waiting to upload: ${count}';
  }

  @override
  String get syncStatusNever => 'Not synced yet';

  @override
  String get syncStatusJustNow => 'Last sync: just now';

  @override
  String get syncStatusMinuteOne => 'Last sync: 1 minute ago';

  @override
  String get syncStatusMinuteTwo => 'Last sync: 2 minutes ago';

  @override
  String syncStatusMinutes(int count) {
    return 'Last sync: ${count} minutes ago';
  }

  @override
  String get syncStatusHourOne => 'Last sync: 1 hour ago';

  @override
  String get syncStatusHourTwo => 'Last sync: 2 hours ago';

  @override
  String syncStatusHours(int count) {
    return 'Last sync: ${count} hours ago';
  }

  @override
  String get syncStatusDayOne => 'Last sync: 1 day ago';

  @override
  String get syncStatusDayTwo => 'Last sync: 2 days ago';

  @override
  String syncStatusDays(int count) {
    return 'Last sync: ${count} days ago';
  }

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncResync => 'Full resync';

  @override
  String get syncResyncSubtitle => 'Upload pending rows, then pull all cloud data again';

  @override
  String get syncResyncTitle => 'Full resync?';

  @override
  String get syncResyncMessage => 'Pending changes will upload first, then all data of your account will be pulled and merged locally.';

  @override
  String get syncResyncConfirm => 'Resync';

  @override
  String get syncEnableBacklogTitle => 'Pending changes';

  @override
  String syncEnableBacklogMessage(int count) {
    return 'There are ${count} local changes not uploaded yet. Upload them now?';
  }

  @override
  String get syncUploadNow => 'Upload now';

  @override
  String get syncUploadLater => 'Later';

  @override
  String get syncToastFirstSuccess => 'Your data is synced.';

  @override
  String get syncToastNeedsRelogin => 'Your session ended. Sign in again to continue syncing.';

  @override
  String get syncConflictTitle => 'Data on this device and in your account';

  @override
  String get syncConflictMessage => 'This device has saved works and reading progress, and your account has other data. Choose how to combine them.';

  @override
  String get syncConflictDifferentTitle => 'This device has data from another account';

  @override
  String get syncConflictDifferentMessage => 'This device has data of a previous user. Choose how to continue without mixing data.';

  @override
  String get syncChoiceMerge => 'Merge data';

  @override
  String get syncChoiceMergeDesc => 'Newest wins for each work, and read chapters are combined without loss.';

  @override
  String get syncChoiceAccountOnly => 'Account data only';

  @override
  String get syncChoiceAccountOnlyDesc => 'Replace device data with your account data.';

  @override
  String get syncChoiceDeviceOnly => 'Device data only';

  @override
  String get syncChoiceDeviceOnlyDesc => 'Replace account data with this device data.';

  @override
  String get syncChoiceRemoveLocal => 'Remove local data';

  @override
  String get syncChoiceRemoveLocalDesc => 'Remove local library, progress and settings, then keep the account data.';

  @override
  String get syncConfirmAccountOnlyTitle => 'Replace local data?';

  @override
  String get syncConfirmAccountOnlyMessage => 'Local library, progress and settings on this device will be removed and replaced by your account data.';

  @override
  String get syncConfirmAccountOnlyConfirm => 'Replace local';

  @override
  String get syncConfirmDeviceOnlyTitle => 'Replace account data?';

  @override
  String get syncConfirmDeviceOnlyMessage => 'Your cloud account data will be removed and replaced with this device data.';

  @override
  String get syncConfirmDeviceOnlyConfirm => 'Replace account';

  @override
  String get syncDefaultBadge => 'Default';

  @override
  String get syncFooter => 'Library, progress, read chapters, bookmarks, history, daily stats and display/reader prefs are synced. Downloads and device settings are not.';

  @override
  String get syncExportTitle => 'Export my data';

  @override
  String get syncExportSubtitle => 'JSON file with library, progress and bookmarks';

  @override
  String get syncExportShareText => 'A copy of my Mlord data';

  @override
  String get syncExportFailed => 'Could not export data';

  @override
  String get profileSignOutChooseMessage => 'Choose what happens to local data on this device.';

  @override
  String get profileSignOutKeepLocal => 'Keep data as guest';

  @override
  String get profileSignOutKeepLocalDesc => 'Library, progress and settings stay on the device without sync.';

  @override
  String get profileSignOutWipeLocal => 'Remove account data from device';

  @override
  String get profileSignOutWipeLocalDesc => 'Local library, progress, bookmarks and settings are removed. Your account data stays in the cloud.';

  @override
  String get profileSignOutPendingTitle => 'Changes not uploaded yet';

  @override
  String profileSignOutPendingMessage(int count) {
    return '${count} changes could not upload before sign out. If you sign out now they stay on this device only.';
  }

  @override
  String get profileSignOutAnyway => 'Sign out anyway';

  @override
  String get networkOffline => 'No internet connection';

  @override
  String get networkBack => 'Back online';
}
