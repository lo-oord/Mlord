import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/l10n/l10n.dart';
import '../../downloads/data/download_notifications.dart';
import '../domain/chapter_notice.dart';

/// Posts the grouped new-chapter notifications.
///
/// The foreground coordinator reuses the app's initialized plugin, while the
/// background isolate creates and initializes its own plugin instance.
class PluginChapterNotifier {
  PluginChapterNotifier({required this.plugin});

  final FlutterLocalNotificationsPlugin plugin;
  static const String channelId = DownloadNotifications.chapterChannel;
  static const String groupKey = 'mlord_new_chapters';
  static const String _icon = 'ic_stat_mlord';
  static const int _summaryId = 950001;
  static const int _maxItems = 8;
  static const int _coverSide = 256;

  bool get _androidReady => !kIsWeb && Platform.isAndroid;

  /// Initializes the plugin in the background isolate.
  Future<void> initializeBackground() async {
    if (!_androidReady) return;
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
    );
  }

  Future<void> ensureChannel(AppLocalizations l10n) async {
    if (!_androidReady) return;
    try {
      final AndroidFlutterLocalNotificationsPlugin? android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          l10n.notifChannelName,
          description: l10n.notifChannelDescription,
          importance: Importance.high,
          playSound: true,
        ),
      );
    } on Object {
      // A channel failure must not stop the check.
    }
  }

  Future<void> showBatch({
    required List<ChapterNotice> notices,
    required AppLocalizations l10n,
    required String appName,
  }) async {
    if (!_androidReady || notices.isEmpty) return;
    final int total = notices.length;
    final List<ChapterNotice> shown = notices.take(_maxItems).toList();
    for (final ChapterNotice notice in shown) {
      final String? cover = notice.coverPath;
      final AndroidNotificationDetails details = AndroidNotificationDetails(
        channelId,
        l10n.notifChannelName,
        channelDescription: l10n.notifChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        groupKey: groupKey,
        largeIcon: cover != null && File(cover).existsSync()
            ? FilePathAndroidBitmap(cover)
            : null,
        styleInformation: BigTextStyleInformation(notice.body),
      );
      try {
        await plugin.show(
          id: notice.id,
          title: notice.title,
          body: notice.body,
          notificationDetails: NotificationDetails(android: details),
          payload: notice.payload,
        );
      } on Object {
        // One failed notification never stops the rest.
      }
    }

    if (total <= 1) return;
    final String summaryText = total > _maxItems
        ? l10n.notifMoreWorks('${total - _maxItems}')
        : l10n.notifSummaryWorks('$total');
    final List<String> lines = <String>[
      for (final ChapterNotice notice in shown) '${notice.title}: ${notice.body}',
    ];
    final AndroidNotificationDetails summary = AndroidNotificationDetails(
      channelId,
      l10n.notifChannelName,
      channelDescription: l10n.notifChannelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      playSound: false,
      enableVibration: false,
      onlyAlertOnce: true,
      groupKey: groupKey,
      setAsGroupSummary: true,
      styleInformation: InboxStyleInformation(
        lines,
        contentTitle: appName,
        summaryText: summaryText,
      ),
    );
    try {
      await plugin.show(
        id: _summaryId,
        title: appName,
        body: summaryText,
        notificationDetails: NotificationDetails(android: summary),
      );
    } on Object {
      // The item notifications are already visible.
    }
  }
}

/// Stable positive id for one work, in a range away from download ids.
int chapterNotificationId(String workKey) {
  int hash = 0x811c9dc5;
  for (final int unit in workKey.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return 0x20000000 | (hash & 0x0fffffff);
}
