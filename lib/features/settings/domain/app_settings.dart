enum AppThemeChoice { dark, light, system }

enum AppFontSize { small, medium, large, xLarge }

/// User preferences kept on disk.
class AppSettings {
  const AppSettings({
    this.theme = AppThemeChoice.dark,
    this.amoled = false,
    this.fontSize = AppFontSize.medium,
    this.languageCode = 'ar',
    this.notificationsEnabled = false,
    this.notifyNewChapters = true,
    this.notifyUpdates = true,
    this.wifiOnlyImages = false,
  });

  static const AppSettings defaults = AppSettings();

  final AppThemeChoice theme;
  final bool amoled;
  final AppFontSize fontSize;
  final String languageCode;
  final bool notificationsEnabled;
  final bool notifyNewChapters;
  final bool notifyUpdates;
  final bool wifiOnlyImages;

  double get textScale => switch (fontSize) {
        AppFontSize.small => 0.88,
        AppFontSize.medium => 1,
        AppFontSize.large => 1.12,
        AppFontSize.xLarge => 1.24,
      };

  AppSettings copyWith({
    AppThemeChoice? theme,
    bool? amoled,
    AppFontSize? fontSize,
    String? languageCode,
    bool? notificationsEnabled,
    bool? notifyNewChapters,
    bool? notifyUpdates,
    bool? wifiOnlyImages,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      amoled: amoled ?? this.amoled,
      fontSize: fontSize ?? this.fontSize,
      languageCode: languageCode ?? this.languageCode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notifyNewChapters: notifyNewChapters ?? this.notifyNewChapters,
      notifyUpdates: notifyUpdates ?? this.notifyUpdates,
      wifiOnlyImages: wifiOnlyImages ?? this.wifiOnlyImages,
    );
  }
}
