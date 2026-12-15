enum AppThemeChoice { dark, light, system }

enum AppFontSize { small, medium, large, xLarge }

/// How the reader lays out the pages of a chapter.
enum ReaderMode { continuous, paged }

/// Page turn direction, for [ReaderMode.paged].
enum ReaderPageDirection { rtl, ltr, vertical }

/// How a reader page fills the screen.
enum ReaderImageFit { fitWidth, fitHeight, original }

/// Reader canvas color, independent of the app theme.
enum ReaderBackground { black, darkGray, white }

/// How long the reader keeps its bars on screen after the last touch.
enum ReaderHideDelay {
  short,
  normal,
  long;

  Duration get duration => switch (this) {
    ReaderHideDelay.short => const Duration(seconds: 2),
    ReaderHideDelay.normal => const Duration(seconds: 3),
    ReaderHideDelay.long => const Duration(seconds: 6),
  };
}

/// User preferences kept on disk.
class AppSettings {
  const AppSettings({
    this.theme = AppThemeChoice.dark,
    this.amoled = false,
    this.fontSize = AppFontSize.medium,
    this.languageCode = 'ar',
    this.notificationsEnabled = false,
    this.notifyNewChapters = true,
    this.notificationIntervalMinutes = 20,
    this.notifyUpdates = true,
    this.wifiOnlyImages = false,
    this.downloadConcurrentChapters = 1,
    this.downloadNotifications = true,
    this.cacheLimitMb = 500,
    this.readerMode = ReaderMode.continuous,
    this.readerDirection = ReaderPageDirection.rtl,
    this.readerFit = ReaderImageFit.fitWidth,
    this.readerBackground = ReaderBackground.black,
    this.readerKeepAwake = true,
    this.readerVolumeKeys = false,
    this.readerShowDivider = true,
    this.readerAutoHide = true,
    this.readerHideDelay = ReaderHideDelay.normal,
    this.activeSourceId = 'teamx',
    this.enabledSources = const <String>{'teamx'},
  });

  static const AppSettings defaults = AppSettings();

  final AppThemeChoice theme;
  final bool amoled;
  final AppFontSize fontSize;
  final String languageCode;
  final bool notificationsEnabled;
  final bool notifyNewChapters;
  final int notificationIntervalMinutes;
  final bool notifyUpdates;
  final bool wifiOnlyImages;
  final int downloadConcurrentChapters;
  final bool downloadNotifications;

  /// Upper bound of the disk image cache in megabytes (250, 500 or 1024).
  final int cacheLimitMb;

  final ReaderMode readerMode;
  final ReaderPageDirection readerDirection;
  final ReaderImageFit readerFit;
  final ReaderBackground readerBackground;
  final bool readerKeepAwake;
  final bool readerVolumeKeys;
  final bool readerShowDivider;
  final bool readerAutoHide;
  final ReaderHideDelay readerHideDelay;

  /// The one source that feeds the feed, explore and new requests.
  final String activeSourceId;

  /// Ids the user turned on before the switch to one active source.
  /// Kept only to migrate old installs.
  final Set<String> enabledSources;

  double get textScale => switch (fontSize) {
    AppFontSize.small => 0.88,
    AppFontSize.medium => 1,
    AppFontSize.large => 1.12,
    AppFontSize.xLarge => 1.24,
  };

  /// True when turning pages must run right to left.
  bool get readerReversed => readerDirection == ReaderPageDirection.rtl;

  AppSettings copyWith({
    AppThemeChoice? theme,
    bool? amoled,
    AppFontSize? fontSize,
    String? languageCode,
    bool? notificationsEnabled,
    bool? notifyNewChapters,
    int? notificationIntervalMinutes,
    bool? notifyUpdates,
    bool? wifiOnlyImages,
    int? downloadConcurrentChapters,
    bool? downloadNotifications,
    int? cacheLimitMb,
    ReaderMode? readerMode,
    ReaderPageDirection? readerDirection,
    ReaderImageFit? readerFit,
    ReaderBackground? readerBackground,
    bool? readerKeepAwake,
    bool? readerVolumeKeys,
    bool? readerShowDivider,
    bool? readerAutoHide,
    ReaderHideDelay? readerHideDelay,
    Set<String>? enabledSources,
    String? activeSourceId,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      amoled: amoled ?? this.amoled,
      fontSize: fontSize ?? this.fontSize,
      languageCode: languageCode ?? this.languageCode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notifyNewChapters: notifyNewChapters ?? this.notifyNewChapters,
      notificationIntervalMinutes:
          notificationIntervalMinutes ?? this.notificationIntervalMinutes,
      notifyUpdates: notifyUpdates ?? this.notifyUpdates,
      wifiOnlyImages: wifiOnlyImages ?? this.wifiOnlyImages,
      downloadConcurrentChapters:
          downloadConcurrentChapters ?? this.downloadConcurrentChapters,
      downloadNotifications:
          downloadNotifications ?? this.downloadNotifications,
      cacheLimitMb: cacheLimitMb ?? this.cacheLimitMb,
      readerMode: readerMode ?? this.readerMode,
      readerDirection: readerDirection ?? this.readerDirection,
      readerFit: readerFit ?? this.readerFit,
      readerBackground: readerBackground ?? this.readerBackground,
      readerKeepAwake: readerKeepAwake ?? this.readerKeepAwake,
      readerVolumeKeys: readerVolumeKeys ?? this.readerVolumeKeys,
      readerShowDivider: readerShowDivider ?? this.readerShowDivider,
      readerAutoHide: readerAutoHide ?? this.readerAutoHide,
      readerHideDelay: readerHideDelay ?? this.readerHideDelay,
      activeSourceId: activeSourceId ?? this.activeSourceId,
      enabledSources: enabledSources ?? this.enabledSources,
    );
  }
}
