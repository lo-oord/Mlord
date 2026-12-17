import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../sync/application/sync_hooks.dart';
import '../../sync/domain/sync_models.dart';
import '../../sync/domain/sync_settings.dart';
import '../data/shared_prefs_settings_repository.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>(
      (Ref ref) =>
          SharedPrefsSettingsRepository(ref.watch(sharedPreferencesProvider)),
    );

class SettingsNotifier extends Notifier<AppSettings> {
  late final SettingsRepository _repository = ref.watch(
    settingsRepositoryProvider,
  );

  @override
  AppSettings build() => _repository.read();

  void setTheme(AppThemeChoice theme) => _save(state.copyWith(theme: theme));

  void setAmoled(bool enabled) => _save(state.copyWith(amoled: enabled));

  void setFontSize(AppFontSize size) => _save(state.copyWith(fontSize: size));

  void setLanguage(String languageCode) =>
      _save(state.copyWith(languageCode: languageCode));

  void setNotificationsEnabled(bool enabled) =>
      _save(state.copyWith(notificationsEnabled: enabled));

  void setNotifyNewChapters(bool enabled) =>
      _save(state.copyWith(notifyNewChapters: enabled));

  void setNotificationIntervalMinutes(int minutes) {
    if (minutes != 20 && minutes != 60 && minutes != 180) return;
    _save(state.copyWith(notificationIntervalMinutes: minutes));
  }

  void setNotifyUpdates(bool enabled) =>
      _save(state.copyWith(notifyUpdates: enabled));

  void setWifiOnlyImages(bool enabled) =>
      _save(state.copyWith(wifiOnlyImages: enabled));

  void setDownloadConcurrentChapters(int value) =>
      _save(state.copyWith(downloadConcurrentChapters: value.clamp(1, 2)));

  void setDownloadNotifications(bool enabled) =>
      _save(state.copyWith(downloadNotifications: enabled));

  void setCacheLimitMb(int value) =>
      _save(state.copyWith(cacheLimitMb: value.clamp(250, 1024)));

  void setReaderMode(ReaderMode mode) =>
      _save(state.copyWith(readerMode: mode));

  void setReaderDirection(ReaderPageDirection direction) =>
      _save(state.copyWith(readerDirection: direction));

  void setReaderFit(ReaderImageFit fit) =>
      _save(state.copyWith(readerFit: fit));

  void setReaderBackground(ReaderBackground background) =>
      _save(state.copyWith(readerBackground: background));

  void setReaderKeepAwake(bool enabled) =>
      _save(state.copyWith(readerKeepAwake: enabled));

  void setReaderVolumeKeys(bool enabled) =>
      _save(state.copyWith(readerVolumeKeys: enabled));

  void setReaderShowDivider(bool enabled) =>
      _save(state.copyWith(readerShowDivider: enabled));

  void setReaderAutoHide(bool enabled) =>
      _save(state.copyWith(readerAutoHide: enabled));

  void setReaderHideDelay(ReaderHideDelay delay) =>
      _save(state.copyWith(readerHideDelay: delay));

  /// Turns one source on and every other source off. The active source can
  /// only change to another registered source, never to nothing.
  void setActiveSource(String id) {
    if (id.isEmpty || id == state.activeSourceId) return;
    _save(
      state.copyWith(
        activeSourceId: id,
        enabledSources: <String>{id},
      ),
    );
  }

  void setSourceEnabled(String id, bool enabled) {
    if (!enabled) return;
    setActiveSource(id);
  }

  /// Applies synced cloud settings without queueing a new outbox row.
  void applySynced(AppSettings next) {
    _repository.write(next);
    state = next;
  }

  void _save(AppSettings next) {
    final bool changed = syncedSettingsChanged(state, next);
    _repository.write(next);
    state = next;
    if (changed) {
      SyncHooks.instance.localChange(SyncTable.userSettings, 'me');
    }
  }
}

final NotifierProvider<SettingsNotifier, AppSettings> settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
