import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _themeKey = 'settings.theme';
  static const String _amoledKey = 'settings.amoled';
  static const String _fontKey = 'settings.fontSize';
  static const String _languageKey = 'settings.language';
  static const String _notificationsKey = 'settings.notifications';
  static const String _newChaptersKey = 'settings.notifyNewChapters';
  static const String _intervalKey = 'settings.notifications.interval';
  static const String _updatesKey = 'settings.notifyUpdates';
  static const String _wifiKey = 'settings.wifiOnlyImages';
  static const String _readerModeKey = 'settings.reader.mode';
  static const String _readerDirectionKey = 'settings.reader.direction';
  static const String _readerFitKey = 'settings.reader.fit';
  static const String _readerBackgroundKey = 'settings.reader.background';
  static const String _readerKeepAwakeKey = 'settings.reader.keepAwake';
  static const String _readerVolumeKey = 'settings.reader.volumeKeys';
  static const String _readerDividerKey = 'settings.reader.showDivider';
  static const String _readerAutoHideKey = 'settings.reader.autoHide';
  static const String _readerHideDelayKey = 'settings.reader.hideDelay';
  static const String _sourcesKey = 'settings.sources.enabled';
  static const String _activeSourceKey = 'settings.sources.active';
  static const String _downloadParallelKey = 'settings.download.parallel';
  static const String _downloadNotifyKey = 'settings.download.notifications';
  static const String _cacheLimitKey = 'settings.cache.limitMb';

  @override
  AppSettings read() {
    const AppSettings defaults = AppSettings.defaults;
    return AppSettings(
      theme: _enumValue(
        AppThemeChoice.values,
        _prefs.getString(_themeKey),
        defaults.theme,
      ),
      amoled: _prefs.getBool(_amoledKey) ?? defaults.amoled,
      fontSize: _enumValue(
        AppFontSize.values,
        _prefs.getString(_fontKey),
        defaults.fontSize,
      ),
      languageCode: _prefs.getString(_languageKey) ?? defaults.languageCode,
      notificationsEnabled:
          _prefs.getBool(_notificationsKey) ?? defaults.notificationsEnabled,
      notifyNewChapters:
          _prefs.getBool(_newChaptersKey) ?? defaults.notifyNewChapters,
      notificationIntervalMinutes: _intervalValue(
        _prefs.getInt(_intervalKey),
        defaults.notificationIntervalMinutes,
      ),
      notifyUpdates: _prefs.getBool(_updatesKey) ?? defaults.notifyUpdates,
      wifiOnlyImages: _prefs.getBool(_wifiKey) ?? defaults.wifiOnlyImages,
      downloadConcurrentChapters:
          _prefs.getInt(_downloadParallelKey) ??
          defaults.downloadConcurrentChapters,
      downloadNotifications:
          _prefs.getBool(_downloadNotifyKey) ?? defaults.downloadNotifications,
      cacheLimitMb:
          _prefs.getInt(_cacheLimitKey) ?? defaults.cacheLimitMb,
      readerMode: _enumValue(
        ReaderMode.values,
        _prefs.getString(_readerModeKey),
        defaults.readerMode,
      ),
      readerDirection: _enumValue(
        ReaderPageDirection.values,
        _prefs.getString(_readerDirectionKey),
        defaults.readerDirection,
      ),
      readerFit: _enumValue(
        ReaderImageFit.values,
        _prefs.getString(_readerFitKey),
        defaults.readerFit,
      ),
      readerBackground: _enumValue(
        ReaderBackground.values,
        _prefs.getString(_readerBackgroundKey),
        defaults.readerBackground,
      ),
      readerKeepAwake:
          _prefs.getBool(_readerKeepAwakeKey) ?? defaults.readerKeepAwake,
      readerVolumeKeys:
          _prefs.getBool(_readerVolumeKey) ?? defaults.readerVolumeKeys,
      readerShowDivider:
          _prefs.getBool(_readerDividerKey) ?? defaults.readerShowDivider,
      readerAutoHide:
          _prefs.getBool(_readerAutoHideKey) ?? defaults.readerAutoHide,
      readerHideDelay: _enumValue(
        ReaderHideDelay.values,
        _prefs.getString(_readerHideDelayKey),
        defaults.readerHideDelay,
      ),
      activeSourceId: _activeSource(),
      enabledSources: _sources(),
    );
  }

  @override
  Future<void> write(AppSettings settings) async {
    await Future.wait(<Future<bool>>[
      _prefs.setString(_themeKey, settings.theme.name),
      _prefs.setBool(_amoledKey, settings.amoled),
      _prefs.setString(_fontKey, settings.fontSize.name),
      _prefs.setString(_languageKey, settings.languageCode),
      _prefs.setBool(_notificationsKey, settings.notificationsEnabled),
      _prefs.setBool(_newChaptersKey, settings.notifyNewChapters),
      _prefs.setInt(_intervalKey, settings.notificationIntervalMinutes),
      _prefs.setBool(_updatesKey, settings.notifyUpdates),
      _prefs.setBool(_wifiKey, settings.wifiOnlyImages),
      _prefs.setString(_readerModeKey, settings.readerMode.name),
      _prefs.setString(_readerDirectionKey, settings.readerDirection.name),
      _prefs.setString(_readerFitKey, settings.readerFit.name),
      _prefs.setString(_readerBackgroundKey, settings.readerBackground.name),
      _prefs.setBool(_readerKeepAwakeKey, settings.readerKeepAwake),
      _prefs.setBool(_readerVolumeKey, settings.readerVolumeKeys),
      _prefs.setBool(_readerDividerKey, settings.readerShowDivider),
      _prefs.setBool(_readerAutoHideKey, settings.readerAutoHide),
      _prefs.setString(_readerHideDelayKey, settings.readerHideDelay.name),
      _prefs.setInt(_downloadParallelKey, settings.downloadConcurrentChapters),
      _prefs.setBool(_downloadNotifyKey, settings.downloadNotifications),
      _prefs.setInt(_cacheLimitKey, settings.cacheLimitMb),
      _prefs.setString(
        _sourcesKey,
        jsonEncode(settings.enabledSources.toList()),
      ),
      _prefs.setString(_activeSourceKey, settings.activeSourceId),
    ]);
  }

  /// One active source. Old installs stored a set, so the first enabled id
  /// becomes the active one and nothing is lost.
  String _activeSource() {
    final String? stored = _prefs.getString(_activeSourceKey);
    if (stored != null && stored.isNotEmpty) return stored;
    final Set<String> legacy = _sources();
    return legacy.isEmpty ? AppSettings.defaults.activeSourceId : legacy.first;
  }

  Set<String> _sources() {
    final String? raw = _prefs.getString(_sourcesKey);
    if (raw == null) return AppSettings.defaults.enabledSources;
    try {
      final List<dynamic> values = jsonDecode(raw) as List<dynamic>;
      return <String>{
        for (final Object? value in values)
          if (value is String) value,
      };
    } on FormatException {
      return AppSettings.defaults.enabledSources;
    }
  }

  int _intervalValue(int? value, int fallback) {
    if (value == 20 || value == 60 || value == 180) return value!;
    return fallback;
  }

  T _enumValue<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final T value in values) {
      if (value.name == name) return value;
    }
    return fallback;
  }
}
