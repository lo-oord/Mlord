import '../../settings/domain/app_settings.dart';

/// Only profile-level display and reader prefs are synced. Device prefs
/// (downloads, cache, notifications, permissions, source choice, keep awake)
/// stay on the device.
Map<String, dynamic> settingsToSyncPayload(AppSettings settings) {
  return <String, dynamic>{
    'theme': settings.theme.name,
    'amoled': settings.amoled,
    'fontSize': settings.fontSize.name,
    'languageCode': settings.languageCode,
    'readerMode': settings.readerMode.name,
    'readerDirection': settings.readerDirection.name,
    'readerFit': settings.readerFit.name,
    'readerBackground': settings.readerBackground.name,
    'readerShowDivider': settings.readerShowDivider,
    'readerAutoHide': settings.readerAutoHide,
    'readerHideDelay': settings.readerHideDelay.name,
    'readerVolumeKeys': settings.readerVolumeKeys,
  };
}

bool syncedSettingsChanged(AppSettings a, AppSettings b) {
  return a.theme != b.theme ||
      a.amoled != b.amoled ||
      a.fontSize != b.fontSize ||
      a.languageCode != b.languageCode ||
      a.readerMode != b.readerMode ||
      a.readerDirection != b.readerDirection ||
      a.readerFit != b.readerFit ||
      a.readerBackground != b.readerBackground ||
      a.readerShowDivider != b.readerShowDivider ||
      a.readerAutoHide != b.readerAutoHide ||
      a.readerHideDelay != b.readerHideDelay ||
      a.readerVolumeKeys != b.readerVolumeKeys;
}

T _enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  if (raw is String) {
    for (final T value in values) {
      if (value.name == raw) return value;
    }
  }
  return fallback;
}

/// Applies synced fields from a cloud row or payload onto the current local
/// settings. Device-only fields are kept as they are.
AppSettings applySyncedSettings(AppSettings current, Map<String, dynamic> data) {
  final Object? rawAmoled = data['amoled'];
  final Object? rawVolume = data['readerVolumeKeys'];
  return current.copyWith(
    theme: _enumOf(AppThemeChoice.values, data['theme'], current.theme),
    amoled: rawAmoled is bool ? rawAmoled : current.amoled,
    fontSize: _enumOf(AppFontSize.values, data['fontSize'], current.fontSize),
    languageCode: data['languageCode'] is String &&
            (data['languageCode'] as String).isNotEmpty
        ? data['languageCode'] as String
        : current.languageCode,
    readerMode: _enumOf(
      ReaderMode.values,
      data['readerMode'],
      current.readerMode,
    ),
    readerDirection: _enumOf(
      ReaderPageDirection.values,
      data['readerDirection'],
      current.readerDirection,
    ),
    readerFit: _enumOf(
      ReaderImageFit.values,
      data['readerFit'],
      current.readerFit,
    ),
    readerBackground: _enumOf(
      ReaderBackground.values,
      data['readerBackground'],
      current.readerBackground,
    ),
    readerShowDivider: data['readerShowDivider'] is bool
        ? data['readerShowDivider'] as bool
        : current.readerShowDivider,
    readerAutoHide: data['readerAutoHide'] is bool
        ? data['readerAutoHide'] as bool
        : current.readerAutoHide,
    readerHideDelay: _enumOf(
      ReaderHideDelay.values,
      data['readerHideDelay'],
      current.readerHideDelay,
    ),
    readerVolumeKeys:
        rawVolume is bool ? rawVolume : current.readerVolumeKeys,
  );
}

/// Resets only the synced fields to defaults, keeping device prefs.
AppSettings resetSyncedSettings(AppSettings current) {
  final AppSettings defaults = AppSettings.defaults;
  return current.copyWith(
    theme: defaults.theme,
    amoled: defaults.amoled,
    fontSize: defaults.fontSize,
    languageCode: defaults.languageCode,
    readerMode: defaults.readerMode,
    readerDirection: defaults.readerDirection,
    readerFit: defaults.readerFit,
    readerBackground: defaults.readerBackground,
    readerShowDivider: defaults.readerShowDivider,
    readerAutoHide: defaults.readerAutoHide,
    readerHideDelay: defaults.readerHideDelay,
    readerVolumeKeys: defaults.readerVolumeKeys,
  );
}
