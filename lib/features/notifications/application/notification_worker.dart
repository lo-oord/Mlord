import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/l10n/l10n.dart';
import '../../settings/data/shared_prefs_settings_repository.dart';
import '../../settings/domain/app_settings.dart';
import '../data/chapter_check_service.dart';
import '../data/chapter_notification_presenter.dart';
import '../data/chapter_watch_store.dart';
import '../data/shared_prefs_notification_repository.dart';

/// Entry point of the WorkManager background isolate.
///
/// It does not use the main Riverpod container or any UI state. It reads the
/// saved settings and library, uses the registered sources, writes the inbox
/// and posts the system notifications.
@pragma('vm:entry-point')
void mlordNotificationCallbackDispatcher() {
  Workmanager().executeTask((String task, Map<String, dynamic>? inputData) async {
    if (task != 'mlordCheckNewChapters') return true;
    try {
      await runBackgroundChapterCheck();
    } on Object {
      // Network and source errors are ignored; the next cycle retries.
    }
    return true;
  });
}

Future<void> runBackgroundChapterCheck() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final AppSettings settings = SharedPrefsSettingsRepository(prefs).read();
  if (!settings.notificationsEnabled || !settings.notifyNewChapters) return;

  final String language = settings.languageCode == 'en' ? 'en' : 'ar';
  final AppLocalizations l10n = lookupAppLocalizations(Locale(language));
  final ChapterWatchStore watchStore = ChapterWatchStore();
  await watchStore.open();
  try {
    final FlutterLocalNotificationsPlugin plugin =
        FlutterLocalNotificationsPlugin();
    final PluginChapterNotifier presenter = PluginChapterNotifier(
      plugin: plugin,
    );
    await presenter.initializeBackground();
    await presenter.ensureChannel(l10n);
    final ChapterCheckService service = ChapterCheckService(
      prefs: prefs,
      watchStore: watchStore,
      inbox: SharedPrefsNotificationRepository(prefs),
      notifier: presenter,
    );
    await service.checkAll(l10n: l10n);
  } finally {
    await watchStore.close();
  }
}
