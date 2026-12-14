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
  static const String _updatesKey = 'settings.notifyUpdates';
  static const String _wifiKey = 'settings.wifiOnlyImages';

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
      notifyUpdates: _prefs.getBool(_updatesKey) ?? defaults.notifyUpdates,
      wifiOnlyImages: _prefs.getBool(_wifiKey) ?? defaults.wifiOnlyImages,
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
      _prefs.setBool(_updatesKey, settings.notifyUpdates),
      _prefs.setBool(_wifiKey, settings.wifiOnlyImages),
    ]);
  }

  T _enumValue<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final T value in values) {
      if (value.name == name) return value;
    }
    return fallback;
  }
}
