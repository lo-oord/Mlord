import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path/path.dart' as p;

/// Texts of the download notifications, already localized by the screen that
/// started the job. The engine only fills the placeholders.
class DownloadNotifyTexts {
  const DownloadNotifyTexts({
    required this.running,
    required this.complete,
    required this.error,
    required this.pause,
    required this.resume,
    required this.cancel,
  });

  final String running;
  final String complete;
  final String error;
  final String pause;
  final String resume;
  final String cancel;
}

/// Posts the download progress and result notifications.
///
/// background_downloader has no large icon support, so the plugin
/// notifications are turned off for our tasks and this class draws them.
class DownloadNotifications {
  DownloadNotifications({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String progressChannel = 'mlord_downloads_progress';
  static const String resultChannel = 'mlord_downloads_results';
  static const String errorChannel = 'mlord_downloads_errors';
  static const String chapterChannel = 'mlord_new_chapters';
  static const String _icon = 'ic_stat_mlord';
  static const int _maxCoverSide = 256;

  final FlutterLocalNotificationsPlugin _plugin;
  final Map<String, String> _scaledCovers = <String, String>{};

  /// The one initialized notifications plugin of the app.
  FlutterLocalNotificationsPlugin get plugin => _plugin;

  /// Called when the user taps a notification. The value is the work key.
  ValueChanged<String>? onOpenWork;

  /// Called when the user taps a new chapter notification.
  ValueChanged<String>? onChapterOpen;

  /// Payload of a chapter notification that launched the app, kept until the
  /// coordinator is ready to navigate.
  String? _launchChapterPayload;

  /// Called when the user taps an action. The value is `action:jobId`.
  ValueChanged<String>? onAction;

  Future<void>? _init;

  bool get _androidReady => !kIsWeb && Platform.isAndroid;

  Future<void> init() async {
    _init ??= _initialize();
    try {
      await _init!;
    } on Object {
      // A broken notification plugin must never stop a download.
    }
  }

  Future<void> _initialize() async {
    if (!_androidReady) return;
    const AndroidInitializationSettings android = AndroidInitializationSettings(
      _icon,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _handleResponse(response);
      },
    );
    try {
      final NotificationAppLaunchDetails? launch = await _plugin
          .getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        final String? payload = launch?.notificationResponse?.payload;
        if (payload != null && payload.startsWith('nl:')) {
          _dispatchChapter(payload);
        }
      }
    } on Object {
      // A missing launch payload only means the app opens on its home tab.
    }
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return;
    // The progress channel stays silent; only the result one uses the sound.
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        progressChannel,
        'Download progress',
        description: 'Shows the progress of running downloads.',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
        showBadge: false,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        resultChannel,
        'Download results',
        description: 'Tells when a download is finished.',
        importance: Importance.defaultImportance,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        errorChannel,
        'Download errors',
        description: 'Tells when a download needs attention.',
        importance: Importance.defaultImportance,
      ),
    );
  }

  void _handleResponse(NotificationResponse response) {
    final String? payload = response.payload;
    final String? actionId = response.actionId;
    if (actionId != null && actionId.isNotEmpty) {
      onAction?.call(actionId);
      return;
    }
    if (payload == null || payload.isEmpty) return;
    if (payload.startsWith('nl:')) {
      _dispatchChapter(payload);
      return;
    }
    onOpenWork?.call(payload);
  }

  void _dispatchChapter(String payload) {
    final ValueChanged<String>? handler = onChapterOpen;
    if (handler != null) {
      handler(payload);
    } else {
      _launchChapterPayload = payload;
    }
  }

  /// Returns and clears the chapter payload that launched the app.
  String? takePendingChapterPayload() {
    final String? payload = _launchChapterPayload;
    _launchChapterPayload = null;
    return payload;
  }

  /// Creates the "New chapters" channel with its localized name.
  Future<void> ensureChapterChannel({
    required String name,
    required String description,
  }) async {
    if (!_androidReady) return;
    await init();
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        AndroidNotificationChannel(
          chapterChannel,
          name,
          description: description,
          importance: Importance.high,
          playSound: true,
        ),
      );
    } on Object {
      // The channel is also created by the background worker when needed.
    }
  }

  /// A single system prompt on Android 13 and newer.
  Future<void> requestPermission() async {
    if (!_androidReady) return;
    await init();
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } on Object {
      // The download continues without notifications.
    }
  }

  Future<bool> canNotify() async {
    if (!_androidReady) return false;
    await init();
    try {
      final bool? enabled = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();
      return enabled ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> showProgress({
    required String jobId,
    required String title,
    required String body,
    required double progress,
    required DownloadNotifyTexts texts,
    required bool paused,
    String? coverPath,
    String? trailing,
  }) async {
    if (!_androidReady) return;
    await init();
    final String cover = await _coverFor(coverPath);
    final int percent = (progress * 100).clamp(0, 100).round();
    final List<AndroidNotificationAction> actions = <AndroidNotificationAction>[
      AndroidNotificationAction(
        paused ? 'resume:$jobId' : 'pause:$jobId',
        paused ? texts.resume : texts.pause,
        showsUserInterface: true,
        cancelNotification: false,
      ),
      AndroidNotificationAction(
        'cancel:$jobId',
        texts.cancel,
        showsUserInterface: true,
      ),
    ];
    final AndroidNotificationDetails details = AndroidNotificationDetails(
      progressChannel,
      'Download progress',
      channelDescription: 'Shows the progress of running downloads.',
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      ongoing: true,
      onlyAlertOnce: true,
      autoCancel: false,
      showProgress: true,
      maxProgress: 100,
      progress: percent,
      indeterminate: progress <= 0 && !paused,
      largeIcon: cover.isEmpty ? null : FilePathAndroidBitmap(cover),
      subText: trailing,
      actions: actions,
      category: AndroidNotificationCategory.progress,
      visibility: NotificationVisibility.public,
    );
    try {
      await _plugin.show(
        id: _idOf(jobId),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: details),
        payload: jobId,
      );
    } on Object {
      // A failed notification never stops the transfer.
    }
  }

  Future<void> showResult({
    required String jobId,
    required String title,
    required String body,
    required bool error,
    String? coverPath,
    String? workKey,
  }) async {
    if (!_androidReady) return;
    await init();
    final String cover = await _coverFor(coverPath);
    final AndroidNotificationDetails details = AndroidNotificationDetails(
      error ? errorChannel : resultChannel,
      error ? 'Download errors' : 'Download results',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      autoCancel: true,
      largeIcon: cover.isEmpty ? null : FilePathAndroidBitmap(cover),
      styleInformation: BigTextStyleInformation(body),
    );
    try {
      await _plugin.show(
        id: _idOf(jobId),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: details),
        payload: workKey,
      );
    } on Object {
      // A failed notification never stops the transfer.
    }
  }

  Future<void> cancel(String jobId) async {
    if (!_androidReady) return;
    await init();
    try {
      await _plugin.cancel(id: _idOf(jobId));
    } on Object {
      // Nothing to clear.
    }
  }

  Future<void> cancelAll() async {
    if (!_androidReady) return;
    await init();
    try {
      await _plugin.cancelAll();
    } on Object {
      // Nothing to clear.
    }
  }

  int _idOf(String jobId) => jobId.hashCode & 0x7fffffff;

  /// Shrinks the saved cover once, because a big bitmap is rejected by the
  /// binder without any error.
  Future<String> _coverFor(String? path) async {
    if (path == null || path.isEmpty) return '';
    final String source = path;
    final String? cached = _scaledCovers[source];
    if (cached != null && await File(cached).exists()) return cached;
    final File original = File(source);
    if (!await original.exists()) return '';
    try {
      final Uint8List bytes = await original.readAsBytes();
      final ui.Codec codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: _maxCoverSide,
        allowUpscaling: false,
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      final ByteData? data = await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      frame.image.dispose();
      codec.dispose();
      if (data == null) return '';
      final File target = File(
        p.join(
          original.parent.path,
          'notif_${p.basenameWithoutExtension(source)}.png',
        ),
      );
      await target.writeAsBytes(data.buffer.asUint8List(), flush: true);
      _scaledCovers[source] = target.path;
      return target.path;
    } on Object {
      return '';
    }
  }
}
