import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/domain/source_ref.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/pending_route.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../downloads/application/downloads_providers.dart';
import '../../downloads/data/download_notifications.dart';
import '../../library/application/library_providers.dart';
import '../../library/application/reading_providers.dart';
import '../../library/domain/library_entry.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../data/chapter_check_service.dart';
import '../data/chapter_notification_presenter.dart';
import '../data/chapter_watch_store.dart';
import '../domain/chapter_notice.dart';
import 'chapter_check_scheduler.dart';
import 'notifications_providers.dart';

/// Wires the new-chapter notifications to the app lifecycle, settings,
/// library changes and notification taps.
final Provider<void> notificationBootstrapProvider = Provider<void>((Ref ref) {
  final ChapterNotificationCoordinator coordinator =
      ChapterNotificationCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  return;
});

class ChapterNotificationCoordinator with WidgetsBindingObserver {
  ChapterNotificationCoordinator(this.ref) {
    WidgetsBinding.instance.addObserver(this);
    _download = ref.read(downloadNotificationsProvider);
    _download.onChapterOpen = _handleTap;
    ref.listen<AppSettings>(settingsProvider, _onSettings);
    ref.listen<Map<String, LibraryEntry>>(libraryProvider, _onLibrary);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
  }

  final Ref ref;
  late final DownloadNotifications _download;
  Future<ChapterWatchStore>? _storeFuture;
  bool _checking = false;
  bool _started = false;
  bool _disposed = false;

  static const int _minForegroundGapMinutes = 5;
  static const String _lastForegroundKey =
      'notifications.lastForegroundCheck';

  AppLocalizations _l10n(String languageCode) =>
      lookupAppLocalizations(Locale(languageCode == 'en' ? 'en' : 'ar'));

  Future<ChapterWatchStore> _store() {
    return _storeFuture ??= () async {
      final ChapterWatchStore store = ChapterWatchStore();
      await store.open();
      return store;
    }();
  }

  Future<void> _start() async {
    if (_started || _disposed) return;
    _started = true;
    final AppSettings settings = ref.read(settingsProvider);
    final AppLocalizations l10n = _l10n(settings.languageCode);
    await _download.init();
    if (_disposed) return;
    _download.onChapterOpen = _handleTap;
    await _download.ensureChapterChannel(
      name: l10n.notifChannelName,
      description: l10n.notifChannelDescription,
    );
    await syncChapterCheckTask(
      enabled: settings.notificationsEnabled,
      notifyChapters: settings.notifyNewChapters,
      intervalMinutes: settings.notificationIntervalMinutes,
    );
    final String? pending = _download.takePendingChapterPayload();
    if (pending != null && !_disposed) _handleTap(pending);
    await _checkForeground();
  }

  void _onSettings(AppSettings? previous, AppSettings next) {
    if (previous == null || _disposed) return;
    final bool enabledChanged =
        previous.notificationsEnabled != next.notificationsEnabled;
    final bool chaptersChanged =
        previous.notifyNewChapters != next.notifyNewChapters;
    final bool intervalChanged =
        previous.notificationIntervalMinutes !=
        next.notificationIntervalMinutes;
    final bool languageChanged = previous.languageCode != next.languageCode;
    if (languageChanged && next.notificationsEnabled) {
      final AppLocalizations l10n = _l10n(next.languageCode);
      unawaited(
        _download.ensureChapterChannel(
          name: l10n.notifChannelName,
          description: l10n.notifChannelDescription,
        ),
      );
    }
    if (enabledChanged || chaptersChanged || intervalChanged) {
      unawaited(
        syncChapterCheckTask(
          enabled: next.notificationsEnabled,
          notifyChapters: next.notifyNewChapters,
          intervalMinutes: next.notificationIntervalMinutes,
          reschedule: intervalChanged,
        ),
      );
      if ((enabledChanged || chaptersChanged) &&
          next.notificationsEnabled &&
          next.notifyNewChapters) {
        unawaited(_checkForeground());
      }
    }
  }

  void _onLibrary(
    Map<String, LibraryEntry>? previous,
    Map<String, LibraryEntry> next,
  ) {
    if (previous == null || _disposed) return;
    for (final MapEntry<String, LibraryEntry> item in next.entries) {
      if (previous.containsKey(item.key)) continue;
      unawaited(_seedWork(item.value));
    }
  }

  /// Records the current chapters of a work as soon as it joins the library,
  /// so its old chapters never send notifications.
  Future<void> _seedWork(LibraryEntry entry) async {
    try {
      if (!ref.read(settingsProvider).notificationsEnabled) return;
      final ChapterWatchStore store = await _store();
      final PluginChapterNotifier presenter = PluginChapterNotifier(
        plugin: _download.plugin,
      );
      final ChapterCheckService service = ChapterCheckService(
        prefs: ref.read(sharedPreferencesProvider),
        watchStore: store,
        inbox: ref.read(notificationRepositoryProvider),
        notifier: presenter,
      );
      await service.seedWork(
        sourceId: entry.sourceId,
        mangaId: entry.mangaId,
      );
    } on Object {
      // The next foreground check seeds the work without a notification.
    }
  }

  Future<void> _checkForeground() async {
    if (_checking || _disposed) return;
    final AppSettings settings = ref.read(settingsProvider);
    if (!settings.notificationsEnabled || !settings.notifyNewChapters) return;
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    final DateTime now = DateTime.now();
    final int last = prefs.getInt(_lastForegroundKey) ?? 0;
    if (last > 0 &&
        now.millisecondsSinceEpoch - last <
            _minForegroundGapMinutes * 60 * 1000) {
      return;
    }
    _checking = true;
    await prefs.setInt(_lastForegroundKey, now.millisecondsSinceEpoch);
    try {
      final AppLocalizations l10n = _l10n(
        ref.read(settingsProvider).languageCode,
      );
      await _download.init();
      await _download.ensureChapterChannel(
        name: l10n.notifChannelName,
        description: l10n.notifChannelDescription,
      );
      final ChapterWatchStore store = await _store();
      if (_disposed) return;
      final PluginChapterNotifier presenter = PluginChapterNotifier(
        plugin: _download.plugin,
      );
      final ChapterCheckService service = ChapterCheckService(
        prefs: prefs,
        watchStore: store,
        inbox: ref.read(notificationRepositoryProvider),
        notifier: presenter,
      );
      await service.checkAll(l10n: l10n);
      if (_disposed) return;
      ref.read(notificationsProvider.notifier).reload();
    } on Object {
      // Offline or source failures stay silent; the next check retries.
    } finally {
      _checking = false;
    }
  }

  void _handleTap(String payload) {
    final ChapterTapPayload? parsed = ChapterTapPayload.tryParse(payload);
    if (parsed == null || _disposed) return;
    unawaited(_openFromPayload(parsed));
  }

  Future<void> _openFromPayload(ChapterTapPayload payload) async {
    try {
      final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
      await prefs.reload();
      if (_disposed) return;
      final NotificationsNotifier inbox = ref.read(
        notificationsProvider.notifier,
      );
      inbox.reload();
      if (payload.notificationId.isNotEmpty) {
        inbox.markRead(payload.notificationId);
      }
    } on Object {
      // Navigation still works when the inbox row is already gone.
    }
    if (_disposed) return;
    final String workKey = mangaKey(payload.sourceId, payload.mangaId);
    final Set<double> read = ref.read(readChaptersProvider)[workKey] ??
        const <double>{};
    final List<double> sorted = <double>[...payload.chapters]..sort();
    double? target;
    for (final double number in sorted) {
      if (!read.contains(number)) {
        target = number;
        break;
      }
    }
    target ??= sorted.isEmpty ? null : sorted.first;
    final String route = target != null
        ? AppRoutes.reader(
            payload.mangaId,
            target,
            source: payload.sourceId,
          )
        : AppRoutes.mangaDetail(payload.mangaId, source: payload.sourceId);
    final GoRouter router = ref.read(appRouterProvider);
    final String location = router.routerDelegate.currentConfiguration.uri.path;
    if (location == AppRoutes.splash) {
      pendingNotificationRoute.value = route;
    } else {
      router.go(route);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _disposed) return;
    unawaited(_onResume());
  }

  Future<void> _onResume() async {
    try {
      final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
      await prefs.reload();
      if (_disposed) return;
      ref.read(notificationsProvider.notifier).reload();
    } on Object {
      // Keep the current list when the disk read fails.
    }
    await _checkForeground();
  }

  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _download.onChapterOpen = null;
    final Future<ChapterWatchStore>? pending = _storeFuture;
    if (pending != null) unawaited(_closeStore(pending));
  }

  Future<void> _closeStore(Future<ChapterWatchStore> pending) async {
    try {
      final ChapterWatchStore store = await pending;
      await store.close();
    } on Object {
      // Nothing to close when the store never opened.
    }
  }
}
