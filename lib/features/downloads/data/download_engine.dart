import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../core/domain/source_ref.dart';
import '../../../core/utils/format.dart';
import '../domain/download_models.dart';
import 'download_notifications.dart';
import 'download_store.dart';

/// Live speed and time left of one running job.
class JobRuntime {
  const JobRuntime({this.speed = 0, this.remaining});

  final int speed;
  final Duration? remaining;
}

/// Runs the page downloads with the system downloader.
///
/// The plugin keeps the transfers in a foreground service and stores them on
/// disk, so they continue when the screen closes or the app is killed. The
/// engine only reacts to the plugin events and keeps the SQLite state in sync.
class DownloadEngine {
  DownloadEngine(this._store, {this.headersOf});

  static const int _maxPagesAtOnce = 6;
  static const Duration _notifyInterval = Duration(milliseconds: 450);
  static const Duration _stallTimeout = Duration(seconds: 20);
  static const Duration _watchdogTick = Duration(seconds: 5);
  static const List<Duration> _retryDelays = <Duration>[
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
  ];

  final DownloadStore _store;

  /// Headers of the source that owns the work, needed by some image hosts.
  final Map<String, String> Function(String sourceId)? headersOf;
  final FileDownloader _downloader = FileDownloader();
  final MemoryTaskQueue _queue = MemoryTaskQueue();

  final ValueNotifier<Map<String, JobRuntime>> runtime =
      ValueNotifier<Map<String, JobRuntime>>(<String, JobRuntime>{});
  final StreamController<Map<String, JobRuntime>> _runtimeStream =
      StreamController<Map<String, JobRuntime>>.broadcast();

  Stream<Map<String, JobRuntime>> get runtimeStream => _runtimeStream.stream;
  final Map<String, Set<String>> _inFlight = <String, Set<String>>{};
  final Map<String, int> _speedByJob = <String, int>{};
  final Map<String, Timer> _notifyTimers = <String, Timer>{};
  final Map<String, Timer> _watchdogs = <String, Timer>{};
  final Map<String, DateTime> _lastActivity = <String, DateTime>{};
  final Set<String> _registeredGroups = <String>{};
  final Map<String, String> _currentChapter = <String, String>{};
  final Map<String, Future<void>> _jobOps = <String, Future<void>>{};
  final Map<String, int> _pageRetries = <String, int>{};
  final Map<String, Timer> _retryTimers = <String, Timer>{};
  final Set<String> _retryWaiting = <String>{};
  final Set<String> _watchdogRecovered = <String>{};
  int _attempt = 0;

  bool _started = false;
  final Completer<void> _pluginReady = Completer<void>();
  Future<void>? _startFuture;
  bool _requiresWifi = false;
  bool _notifications = true;
  int _chaptersAtOnce = 2;
  VoidCallback? onNotificationTap;
  DownloadNotifications? _notifier;

  bool get requiresWifi => _requiresWifi;
  bool get notifications => _notifications;

  Future<void> start({
    required bool requiresWifi,
    required int chaptersAtOnce,
    bool notifications = true,
    DownloadNotifications? notifier,
    VoidCallback? onTap,
  }) async {
    _requiresWifi = requiresWifi;
    _notifications = notifications;
    _chaptersAtOnce = chaptersAtOnce.clamp(1, 2);
    onNotificationTap = onTap;
    if (notifier != null) _notifier = notifier;
    final Future<void>? existing = _startFuture;
    if (existing != null) {
      await existing;
      if (notifier != null) unawaited(notifier.init());
      return;
    }
    _started = true;

    _queue
      ..maxConcurrent = _maxPagesAtOnce
      ..maxConcurrentByHost = _maxPagesAtOnce
      ..maxConcurrentByGroup = _maxPagesAtOnce;
    _downloader.addTaskQueue(_queue);
    _downloader.registerCallbacks(
      taskNotificationTapCallback: (Task task, NotificationType type) {
        onNotificationTap?.call();
      },
    );
    _startFuture = _startInternal(notifier);
    await _startFuture;
  }

  /// One readiness future that every enqueue path waits for. Calling it before
  /// [start] is safe: it starts the engine once with the current settings.
  Future<void> ensureReady() {
    if (_startFuture == null) {
      final Future<void> started = start(
        requiresWifi: _requiresWifi,
        chaptersAtOnce: _chaptersAtOnce,
        notifications: _notifications,
        notifier: _notifier,
        onTap: onNotificationTap,
      );
      unawaited(started.catchError((Object _) {}));
    }
    return _pluginReady.future;
  }

  Future<void> _startInternal(DownloadNotifications? notifier) async {
    try {
      // Activate the plugin database tracking before any task is enqueued.
      await _downloader.start(autoCleanDatabase: true);
    } on Object {
      // Tasks can still run even when database tracking fails.
    }
    if (!_pluginReady.isCompleted) _pluginReady.complete();
    if (notifier != null) {
      // Notifications initialize in the background and never block downloads.
      unawaited(notifier.init());
    }
    try {
      await _adoptPersistedTasks();
    } on Object {
      // One broken stored job must not stop the rest of the queue.
    }
  }

  void updateSettings({
    required bool requiresWifi,
    required int chaptersAtOnce,
    bool? notifications,
  }) {
    _requiresWifi = requiresWifi;
    if (notifications != null) _notifications = notifications;
    _chaptersAtOnce = chaptersAtOnce.clamp(1, 2);
  }

  void attachNotifier(DownloadNotifications notifier) {
    _notifier = notifier;
    unawaited(notifier.init());
  }

  void _ensureGroup(String jobId) {
    final String group = groupOf(jobId);
    if (!_registeredGroups.add(group)) return;
    // Callbacks are keyed by group, so each job group must register once.
    _downloader.registerCallbacks(
      group: group,
      taskStatusCallback: _onStatus,
      taskProgressCallback: _onProgress,
    );
  }

  /// Tasks that survived a kill are already on disk. Count their files as done
  /// and enqueue the rest.
  Future<void> _adoptPersistedTasks() async {
    final DownloadSnapshot snapshot = await _store.snapshot();
    for (final DownloadJob job in snapshot.jobs) {
      // A job the user paused stays paused after a restart.
      if (!job.state.isActive || job.state == DownloadState.paused) continue;
      _ensureGroup(job.id);
      for (final DownloadChapter chapter in job.chapters) {
        if (chapter.state == ChapterDownloadState.completed) continue;
        await _reconcileChapterFiles(job.mangaId, chapter.number);
      }
      await _store.setJobState(job.id, DownloadState.queued);
      await pump(job.id);
    }
  }

  Future<void> _reconcileChapterFiles(String mangaId, double chapter) async {
    final List<DownloadPageRow> pages = await _store.pagesOfChapter(
      mangaId,
      chapter,
    );
    for (final DownloadPageRow page in pages) {
      final File file = File(page.path);
      if (await file.exists()) {
        final int size = await file.length();
        if (size > 0) {
          if (page.state != 'done' || page.bytes != size) {
            await _store.markPageDone(
              mangaId,
              chapter,
              page.index,
              size,
            );
          }
          continue;
        }
        await file.delete();
      }
      if (page.state == 'done' || page.bytes > 0) {
        await _store.markPageQueued(mangaId, chapter, page.index);
      }
    }
  }

  Future<void> _reconcileJobFiles(String jobId) async {
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    for (final DownloadChapter chapter in chapters) {
      if (chapter.state == ChapterDownloadState.completed) continue;
      await _reconcileChapterFiles(chapter.mangaId, chapter.number);
      final (int done, int bytes) = await _store.chapterBytes(
        chapter.mangaId,
        chapter.number,
      );
      final List<DownloadPageRow> pages = await _store.pagesOfChapter(
        chapter.mangaId,
        chapter.number,
      );
      await _store.markChapterProgress(
        chapter.mangaId,
        chapter.number,
        donePages: done,
        bytes: bytes,
      );
      if (pages.isNotEmpty && done >= pages.length) {
        await _store.setChapterState(
          chapter.mangaId,
          chapter.number,
          ChapterDownloadState.completed,
        );
      }
    }
  }

  // ============================== Enqueue ==============================

  String groupOf(String jobId) => 'mlord-$jobId';

  Future<void> enqueueChapter({
    required String jobId,
    required String mangaId,
    required double chapter,
    required String title,
  }) async {
    await ensureReady();
    await _reconcileChapterFiles(mangaId, chapter);
    final List<DownloadPageRow> pages = await _store.queuedPages(
      mangaId,
      chapter,
    );
    if (pages.isEmpty) {
      await _completeChapter(jobId, mangaId, chapter);
      return;
    }
    _ensureGroup(jobId);
    final Set<String> flight = _inFlight.putIfAbsent(
      jobId,
      () => <String>{},
    );
    for (final DownloadPageRow page in pages) {
      _addPageTask(
        jobId: jobId,
        mangaId: mangaId,
        chapter: chapter,
        title: title,
        page: page,
        flight: flight,
      );
    }
  }

  void _addPageTask({
    required String jobId,
    required String mangaId,
    required double chapter,
    required String title,
    required DownloadPageRow page,
    required Set<String> flight,
  }) {
    final String prefix = _taskId(mangaId, chapter, page.index);
    if (flight.any((String id) => id.startsWith(prefix))) return;
    final int attempt = ++_attempt;
    final String taskId = '${prefix}_$attempt';
    final String sourceId = MangaRef.fromKey(mangaId).sourceId;
    final Map<String, String> headers =
        headersOf?.call(sourceId) ?? const <String, String>{};
    final DownloadTask task = DownloadTask(
      taskId: taskId,
      url: page.url,
      filename: _filenameOf(page.url, page.index),
      directory: _folderOf(mangaId, chapter),
      baseDirectory: BaseDirectory.applicationSupport,
      group: groupOf(jobId),
      updates: Updates.statusAndProgress,
      // Retries are handled here with explicit 1s / 2s / 4s delays.
      retries: 0,
      allowPause: true,
      requiresWiFi: _requiresWifi,
      headers: headers.isEmpty ? null : headers,
      metaData: jsonEncode(<String, Object>{
        'm': mangaId,
        'c': chapter,
        'i': page.index,
      }),
      displayName: title,
      // This class draws the notifications, so the plugin one would double
      // them and it has no large icon support.
      notificationConfig: null,
    );
    _queue.add(task);
    flight.add(taskId);
  }

  Future<void> _enqueuePage(String jobId, _TaskMeta meta) async {
    await ensureReady();
    final Map<String, Object?>? row = await _store.job(jobId);
    if (row == null) return;
    final DownloadPageRow? page = await _store.page(
      meta.mangaId,
      meta.chapter,
      meta.index,
    );
    if (page == null) return;
    final Set<String> flight = _inFlight.putIfAbsent(
      jobId,
      () => <String>{},
    );
    _ensureGroup(jobId);
    _addPageTask(
      jobId: jobId,
      mangaId: meta.mangaId,
      chapter: meta.chapter,
      title: row['title'] as String? ?? '',
      page: page,
      flight: flight,
    );
  }

  // ============================== Events ==============================

  Future<void> _onStatus(TaskStatusUpdate update) async {
    try {
      final Task task = update.task;
      if (task is! DownloadTask) return;
      final _TaskMeta meta = _metaOf(task);
      final String? jobId = _jobIdOf(task.group);
      if (jobId == null) return;
      _touch(jobId);
      final Set<String>? flight = _inFlight[jobId];

      switch (update.status) {
        case TaskStatus.complete:
          flight?.remove(task.taskId);
          _speedByJob[jobId] = 0;
          await _onPageComplete(jobId, meta, task);
        case TaskStatus.failed || TaskStatus.notFound:
          flight?.remove(task.taskId);
          _speedByJob[jobId] = 0;
          await _handlePageFailure(jobId, meta);
        case TaskStatus.canceled:
          flight?.remove(task.taskId);
        case TaskStatus.paused ||
            TaskStatus.enqueued ||
            TaskStatus.waitingToRetry ||
            TaskStatus.running:
          break;
      }
      _publishRuntime(jobId);
      _scheduleNotify(jobId);
    } on Object {
      // A plugin callback error must not stop the other page updates.
    }
  }

  Future<void> _onPageComplete(
    String jobId,
    _TaskMeta meta,
    DownloadTask task,
  ) async {
    final int size = await _sizeOf(task, meta);
    if (size <= 0) {
      await _handlePageFailure(jobId, meta);
      return;
    }
    _clearPageRetry(jobId, meta);
    await _store.markPageDone(meta.mangaId, meta.chapter, meta.index, size);
    await _afterPage(jobId, meta);
  }

  Future<void> _handlePageFailure(String jobId, _TaskMeta meta) async {
    final String key = _pageKey(jobId, meta.chapter, meta.index);
    final DownloadPageRow? page = await _store.page(
      meta.mangaId,
      meta.chapter,
      meta.index,
    );
    if (page != null) {
      final File file = File(page.path);
      if (await file.exists()) {
        final int size = await file.length();
        if (size > 0) {
          // The file reached the disk even when the event reported a failure.
          _clearPageRetry(jobId, meta);
          await _store.markPageDone(
            meta.mangaId,
            meta.chapter,
            meta.index,
            size,
          );
          await _afterPage(jobId, meta);
          return;
        }
        await file.delete();
      }
    }
    final int retries = _pageRetries[key] ?? 0;
    if (retries < _retryDelays.length) {
      _pageRetries[key] = retries + 1;
      _retryWaiting.add(key);
      _retryTimers.remove(key)?.cancel();
      _touch(jobId);
      _retryTimers[key] = Timer(_retryDelays[retries], () {
        _retryTimers.remove(key);
        unawaited(_retryPage(jobId, meta));
      });
      return;
    }
    _clearPageRetry(jobId, meta);
    await _store.markPageFailed(meta.mangaId, meta.chapter, meta.index);
    await _afterPage(jobId, meta);
  }

  Future<void> _retryPage(String jobId, _TaskMeta meta) async {
    final String key = _pageKey(jobId, meta.chapter, meta.index);
    try {
      final Map<String, Object?>? row = await _store.job(jobId);
      if (row == null) return;
      final DownloadState state = DownloadState.values.firstWhere(
        (DownloadState value) => value.name == row['state'],
        orElse: () => DownloadState.queued,
      );
      if (state != DownloadState.running && state != DownloadState.queued) {
        return;
      }
      await _enqueuePage(jobId, meta);
    } on Object {
      // The watchdog reconciles and fails the job if the page stays missing.
    } finally {
      _retryWaiting.remove(key);
    }
  }

  void _onProgress(TaskProgressUpdate update) {
    final String? jobId = _jobIdOf(update.task.group);
    if (jobId == null) return;
    _touch(jobId);
    // The plugin reports the current speed, not a running total.
    final double speedMb = update.hasNetworkSpeed ? update.networkSpeed : 0;
    _speedByJob[jobId] = (speedMb * 1024 * 1024).round();
    _publishRuntime(jobId);
    _scheduleNotify(jobId);
  }

  void _touch(String jobId) {
    _lastActivity[jobId] = DateTime.now();
  }

  void _armWatchdog(String jobId) {
    _watchdogs.remove(jobId)?.cancel();
    _touch(jobId);
    _watchdogs[jobId] = Timer.periodic(_watchdogTick, (_) {
      unawaited(_checkWatchdog(jobId));
    });
  }

  void _cancelWatchdog(String jobId) {
    _watchdogs.remove(jobId)?.cancel();
    _lastActivity.remove(jobId);
  }

  Future<void> _checkWatchdog(String jobId) async {
    if (!_watchdogs.containsKey(jobId)) return;
    final DateTime? last = _lastActivity[jobId];
    if (last == null) {
      _touch(jobId);
      return;
    }
    if (DateTime.now().difference(last) < _stallTimeout) return;
    await _serialize(jobId, () => _recoverStuck(jobId));
  }

  Future<void> _recoverStuck(String jobId) async {
    if (!_watchdogs.containsKey(jobId)) return;
    final Map<String, Object?>? row = await _store.job(jobId);
    if (row == null) return;
    final DownloadState state = DownloadState.values.firstWhere(
      (DownloadState value) => value.name == row['state'],
      orElse: () => DownloadState.queued,
    );
    if (state != DownloadState.running) return;

    await _reconcileJobFiles(jobId);
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    if (chapters.isNotEmpty &&
        chapters.every((DownloadChapter chapter) => chapter.isDone)) {
      await _pumpJob(jobId);
      return;
    }

    // Redeliver once automatically before giving up.
    if (_watchdogRecovered.add(jobId)) {
      await _downloader.cancelAll(group: groupOf(jobId));
      _queue.removeTasksWithGroup(groupOf(jobId));
      _clearJobRetries(jobId);
      _inFlight.remove(jobId);
      for (final DownloadChapter chapter in chapters) {
        if (chapter.state == ChapterDownloadState.queued ||
            chapter.state == ChapterDownloadState.running) {
          await _store.setChapterState(
            chapter.mangaId,
            chapter.number,
            ChapterDownloadState.queued,
          );
        }
      }
      _touch(jobId);
      await _pumpJob(jobId);
      return;
    }

    await _failStuckJob(jobId);
  }

  Future<void> _failStuckJob(String jobId) async {
    await _reconcileJobFiles(jobId);
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    if (chapters.isNotEmpty &&
        chapters.every((DownloadChapter chapter) => chapter.isDone)) {
      await _pumpJob(jobId);
      return;
    }
    _cancelWatchdog(jobId);
    await _downloader.cancelAll(group: groupOf(jobId));
    _queue.removeTasksWithGroup(groupOf(jobId));
    _clearJobRetries(jobId);
    _inFlight.remove(jobId);
    _speedByJob.remove(jobId);
    for (final DownloadChapter chapter in chapters) {
      if (chapter.state == ChapterDownloadState.completed) continue;
      await _store.setChapterState(
        chapter.mangaId,
        chapter.number,
        ChapterDownloadState.failed,
      );
    }
    await _store.setJobState(
      jobId,
      DownloadState.failed,
      error: 'no_progress',
    );
    _notifyTimers.remove(jobId)?.cancel();
    _publishRuntime(jobId);
    await _showResult(
      jobId,
      allDone: false,
      chapters: await _store.chaptersOfJob(jobId),
    );
  }

  Future<int> _sizeOf(DownloadTask task, _TaskMeta meta) async {
    final File file = File(
      p.joinAll(<String>[
        _store.root.path,
        'images',
        _safe(meta.mangaId),
        formatChapterNumber(meta.chapter),
        _filenameOf(task.url, meta.index),
      ]),
    );
    if (await file.exists()) return file.length();
    return 0;
  }

  Future<void> _afterPage(String jobId, _TaskMeta meta) async {
    final (int done, int bytes) = await _store.chapterBytes(
      meta.mangaId,
      meta.chapter,
    );
    final List<DownloadPageRow> pages = await _store.pagesOfChapter(
      meta.mangaId,
      meta.chapter,
    );
    await _store.markChapterProgress(
      meta.mangaId,
      meta.chapter,
      donePages: done,
      bytes: bytes,
    );
    if (pages.isNotEmpty && done >= pages.length) {
      await _completeChapter(jobId, meta.mangaId, meta.chapter);
    } else {
      await _failChapterIfStuck(jobId, meta);
    }
    await pump(jobId);
  }

  Future<void> _failChapterIfStuck(String jobId, _TaskMeta meta) async {
    await _reconcileChapterFiles(meta.mangaId, meta.chapter);
    final List<DownloadPageRow> pages = await _store.pagesOfChapter(
      meta.mangaId,
      meta.chapter,
    );
    if (pages.isEmpty) return;
    final (int done, int bytes) = await _store.chapterBytes(
      meta.mangaId,
      meta.chapter,
    );
    if (done >= pages.length) {
      await _store.markChapterProgress(
        meta.mangaId,
        meta.chapter,
        donePages: done,
        bytes: bytes,
      );
      await _completeChapter(jobId, meta.mangaId, meta.chapter);
      return;
    }
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    final bool chapterDone = chapters.any(
      (DownloadChapter chapter) =>
          chapter.mangaId == meta.mangaId &&
          chapter.number == meta.chapter &&
          chapter.state == ChapterDownloadState.completed,
    );
    if (chapterDone) return;
    final Set<String> flight = _inFlight[jobId] ?? <String>{};
    // Only a task that is still in flight or waiting for a retry keeps the
    // chapter open. Pages already on disk are not a reason to wait.
    final bool waiting = pages.any((DownloadPageRow page) {
      final String prefix = _taskId(meta.mangaId, meta.chapter, page.index);
      final String key = _pageKey(jobId, meta.chapter, page.index);
      return _retryWaiting.contains(key) ||
          flight.any((String id) => id.startsWith(prefix));
    });
    if (waiting) return;
    await _store.setChapterState(
      meta.mangaId,
      meta.chapter,
      ChapterDownloadState.failed,
    );
  }

  // ============================== Pump ==============================

  Future<void> _serialize(String jobId, Future<void> Function() action) {
    final Future<void>? previous = _jobOps[jobId];
    final Future<void> run = () async {
      if (previous != null) {
        try {
          await previous;
        } on Object {
          // The next step still runs after a failed earlier operation.
        }
      }
      await action();
    }();
    _jobOps[jobId] = run;
    return run.whenComplete(() {
      if (identical(_jobOps[jobId], run)) _jobOps.remove(jobId);
    });
  }

  Future<void> pump(String jobId) => _serialize(jobId, () => _pumpJob(jobId));

  Future<void> _pumpJob(String jobId) async {
    await ensureReady();
    final Map<String, Object?>? row = await _store.job(jobId);
    if (row == null) return;
    DownloadState state = DownloadState.values.firstWhere(
      (DownloadState value) => value.name == row['state'],
      orElse: () => DownloadState.queued,
    );
    if (state == DownloadState.paused || state == DownloadState.canceled) {
      return;
    }
    if (state == DownloadState.queued ||
        state == DownloadState.waitingNetwork ||
        state == DownloadState.failed ||
        state == DownloadState.partial) {
      state = DownloadState.running;
      await _store.setJobState(jobId, state);
    }
    if (state != DownloadState.running) return;
    _armWatchdog(jobId);

    while (true) {
      final List<DownloadChapter> active = await _store.activeChapters(jobId);
      final int running = active
          .where(
            (DownloadChapter chapter) =>
                chapter.state == ChapterDownloadState.running,
          )
          .length;
      if (running >= _chaptersAtOnce) break;
      final DownloadChapter? next = await _store.startNextChapter(jobId);
      if (next == null) break;
      await enqueueChapter(
        jobId: jobId,
        mangaId: next.mangaId,
        chapter: next.number,
        title: row['title']! as String,
      );
    }

    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    if (chapters.isEmpty) return;
    final bool hasActive = chapters.any(
      (DownloadChapter chapter) =>
          chapter.state == ChapterDownloadState.queued ||
          chapter.state == ChapterDownloadState.running,
    );
    if (!hasActive) {
      await _finishJob(jobId);
    } else {
      _scheduleNotify(jobId);
    }
  }

  Future<void> _completeChapter(
    String jobId,
    String mangaId,
    double chapter,
  ) async {
    final (int done, int bytes) = await _store.chapterBytes(mangaId, chapter);
    await _store.markChapterProgress(
      mangaId,
      chapter,
      donePages: done,
      bytes: bytes,
    );
    await _store.setChapterState(
      mangaId,
      chapter,
      ChapterDownloadState.completed,
    );
  }

  Future<void> _finishJob(String jobId) async {
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    if (chapters.isEmpty) return;
    final int completed = chapters
        .where((DownloadChapter c) => c.isDone)
        .length;
    final bool allDone = completed == chapters.length;
    final DownloadState state = allDone
        ? DownloadState.completed
        : completed > 0
        ? DownloadState.partial
        : DownloadState.failed;
    await _store.setJobState(
      jobId,
      state,
      error: allDone ? null : 'chapter_failed',
    );
    _cancelWatchdog(jobId);
    _clearJobRetries(jobId);
    _watchdogRecovered.remove(jobId);
    _inFlight.remove(jobId);
    _speedByJob.remove(jobId);
    _notifyTimers.remove(jobId)?.cancel();
    _publishRuntime(jobId);
    await _showResult(jobId, allDone: allDone, chapters: chapters);
  }

  // ============================== Retry state ==============================

  String _pageKey(String jobId, double chapter, int index) =>
      '$jobId|${chapter.toStringAsFixed(3)}|$index';

  void _clearPageRetry(String jobId, _TaskMeta meta) {
    final String key = _pageKey(jobId, meta.chapter, meta.index);
    _retryTimers.remove(key)?.cancel();
    _retryWaiting.remove(key);
    _pageRetries.remove(key);
  }

  void _clearJobRetries(String jobId) {
    final String prefix = '$jobId|';
    _pageRetries.removeWhere((String key, int _) => key.startsWith(prefix));
    _retryWaiting.removeWhere((String key) => key.startsWith(prefix));
    for (final String key in _retryTimers.keys
        .where((String key) => key.startsWith(prefix))
        .toList(growable: false)) {
      _retryTimers.remove(key)?.cancel();
    }
  }

  // ============================== Control ==============================

  Future<void> pause(String jobId) {
    return _serialize(jobId, () async {
      await _downloader.pauseAll(group: groupOf(jobId));
      _cancelWatchdog(jobId);
      await _store.setJobState(jobId, DownloadState.paused);
      _scheduleNotify(jobId);
    });
  }

  Future<void> resume(String jobId) async {
    await _store.setJobState(jobId, DownloadState.queued);
    await _serialize(jobId, () async {
      await _downloader.resumeAll(group: groupOf(jobId));
      final Map<String, Object?>? row = await _store.job(jobId);
      if (row == null) return;
      await _pumpJob(jobId);
      // A retry that was waiting when the job was paused is picked up here.
      final List<DownloadChapter> active = await _store.activeChapters(jobId);
      for (final DownloadChapter chapter in active) {
        if (chapter.state != ChapterDownloadState.running) continue;
        await enqueueChapter(
          jobId: jobId,
          mangaId: chapter.mangaId,
          chapter: chapter.number,
          title: row['title'] as String? ?? '',
        );
      }
    });
  }

  Future<void> cancel(String jobId) {
    return _serialize(jobId, () async {
      await _downloader.cancelAll(group: groupOf(jobId));
      _queue.removeTasksWithGroup(groupOf(jobId));
      _cancelWatchdog(jobId);
      _clearJobRetries(jobId);
      _watchdogRecovered.remove(jobId);
      _inFlight.remove(jobId);
      _speedByJob.remove(jobId);
      _notifyTimers.remove(jobId)?.cancel();
      await _store.setJobState(jobId, DownloadState.canceled);
      await _notifier?.cancel(jobId);
      _publishRuntime(jobId);
    });
  }

  Future<void> retry(String jobId) {
    return _serialize(jobId, () async {
      _clearJobRetries(jobId);
      _watchdogRecovered.remove(jobId);
      final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
      for (final DownloadChapter chapter in chapters) {
        if (chapter.state != ChapterDownloadState.failed) continue;
        await _store.resetFailedPages(chapter.mangaId, chapter.number);
        await _store.setChapterState(
          chapter.mangaId,
          chapter.number,
          ChapterDownloadState.queued,
        );
      }
      await _store.setJobState(jobId, DownloadState.queued);
      await _pumpJob(jobId);
    });
  }

  /// Retries one chapter from the pages that are not on disk yet.
  Future<void> retryChapter(String mangaId, double chapter) async {
    await _store.resetFailedPages(mangaId, chapter);
    await _store.setChapterState(
      mangaId,
      chapter,
      ChapterDownloadState.queued,
    );
    final DownloadSnapshot snapshot = await _store.snapshot();
    for (final DownloadJob job in snapshot.jobs) {
      if (job.mangaId != mangaId) continue;
      final bool relevant =
          job.state.isActive ||
          job.state == DownloadState.failed ||
          job.state == DownloadState.partial;
      if (!relevant) continue;
      await _serialize(job.id, () async {
        _clearJobRetries(job.id);
        _watchdogRecovered.remove(job.id);
        if (job.state != DownloadState.running) {
          await _store.setJobState(job.id, DownloadState.queued);
        }
        await _pumpJob(job.id);
      });
      return;
    }
  }

  // ============================== Notifications ==============================

  void _scheduleNotify(String jobId) {
    if (!_notifications || _notifier == null) return;
    _notifyTimers[jobId]?.cancel();
    _notifyTimers[jobId] = Timer(_notifyInterval, () {
      _notifyTimers.remove(jobId);
      unawaited(_showProgress(jobId));
    });
  }

  Future<void> _showProgress(String jobId) async {
    final DownloadNotifications? notifier = _notifier;
    if (notifier == null || !_notifications) return;
    final Map<String, Object?>? row = await _store.job(jobId);
    if (row == null) return;
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    if (chapters.isEmpty) return;
    final DownloadState state = DownloadState.values.firstWhere(
      (DownloadState value) => value.name == row['state'],
      orElse: () => DownloadState.queued,
    );
    if (!state.isActive) return;
    final int totalPages = chapters.fold<int>(
      0,
      (int sum, DownloadChapter c) => sum + c.pageCount,
    );
    final int donePages = chapters.fold<int>(
      0,
      (int sum, DownloadChapter c) => sum + c.donePages,
    );
    final double progress = totalPages == 0 ? 0 : donePages / totalPages;
    final int percent = (progress * 100).clamp(0, 100).round();
    final int completed = chapters.where((DownloadChapter c) => c.isDone).length;
    final DownloadChapter? running = chapters
        .where((DownloadChapter c) => c.state == ChapterDownloadState.running)
        .firstOrNull;
    if (running != null) {
      _currentChapter[jobId] = formatChapterNumber(running.number);
    }
    final String template = (row['notif_running'] as String?) ?? '';
    final String body = _fill(template, <String, String>{
      'done': '$completed',
      'total': '${chapters.length}',
      'percent': '$percent',
      'chapter': _currentChapter[jobId] ?? '',
    });
    final DownloadNotifyTexts texts = DownloadNotifyTexts(
      running: template,
      complete: (row['notif_complete'] as String?) ?? '',
      error: (row['notif_error'] as String?) ?? '',
      pause: (row['notif_pause'] as String?) ?? '',
      resume: (row['notif_resume'] as String?) ?? '',
      cancel: (row['notif_cancel'] as String?) ?? '',
    );
    await notifier.showProgress(
      jobId: jobId,
      title: (row['title'] as String?) ?? '',
      body: body,
      progress: progress,
      texts: texts,
      paused: state == DownloadState.paused,
      coverPath: row['cover_path'] as String?,
      trailing: '$completed/${chapters.length} • $percent%',
    );
  }

  Future<void> _showResult(
    String jobId, {
    required bool allDone,
    required List<DownloadChapter> chapters,
  }) async {
    final DownloadNotifications? notifier = _notifier;
    if (notifier == null || !_notifications) return;
    final Map<String, Object?>? row = await _store.job(jobId);
    if (row == null) return;
    await notifier.showResult(
      jobId: jobId,
      title: (row['title'] as String?) ?? '',
      body: allDone
          ? (row['notif_complete'] as String? ?? '')
          : (row['notif_error'] as String? ?? ''),
      error: !allDone,
      coverPath: row['cover_path'] as String?,
      workKey: _workKeyOf(row),
    );
  }

  String _workKeyOf(Map<String, Object?> row) => mangaKey(
    row['source_id'] as String? ?? '',
    row['manga_id'] as String? ?? '',
  );

  String _fill(String template, Map<String, String> values) {
    String result = template;
    for (final MapEntry<String, String> entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return result;
  }

  // ============================== Helpers ==============================

  void _publishRuntime(String jobId) {
    final int speed = _speedByJob[jobId] ?? 0;
    runtime.value = <String, JobRuntime>{
      ...runtime.value,
      jobId: JobRuntime(speed: speed),
    };
    if (!_runtimeStream.isClosed) _runtimeStream.add(runtime.value);
  }

  _TaskMeta _metaOf(DownloadTask task) {
    final String raw = task.metaData;
    if (raw.startsWith('{')) {
      try {
        final Map<String, Object?> json =
            (jsonDecode(raw) as Map<String, dynamic>).cast<String, Object?>();
        return _TaskMeta(
          mangaId: json['m'] as String? ?? '',
          chapter: (json['c'] as num?)?.toDouble() ?? 0.0,
          index: (json['i'] as num?)?.toInt() ?? 0,
        );
      } on Object {
        // Fall through to the legacy format.
      }
    }
    // Legacy tasks used '|' as separator, which collides with a composite key.
    final List<String> parts = raw.split('|');
    if (parts.length >= 4) {
      return _TaskMeta(
        mangaId: '${parts[0]}|${parts[1]}',
        chapter: double.tryParse(parts[2]) ?? 0,
        index: int.tryParse(parts[3]) ?? 0,
      );
    }
    return const _TaskMeta(mangaId: '', chapter: 0.0, index: 0);
  }

  String? _jobIdOf(String group) {
    if (!group.startsWith('mlord-')) return null;
    return group.substring('mlord-'.length);
  }

  String _folderOf(String mangaId, double chapter) =>
      'downloads/images/${_safe(mangaId)}/${formatChapterNumber(chapter)}';

  String _taskId(String mangaId, double chapter, int index) =>
      'p_${_safe(mangaId)}_${formatChapterNumber(chapter).replaceAll('.', '_')}_$index';

  String _filenameOf(String url, int index) {
    final String path = Uri.tryParse(url)?.path ?? url;
    String ext = p.extension(path).replaceAll('.', '').toLowerCase();
    if (ext == 'jpeg') ext = 'jpg';
    if (ext.isEmpty || ext.length > 5) ext = 'jpg';
    return 'page_${index.toString().padLeft(3, '0')}.$ext';
  }

  String _safe(String value) =>
      value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  Future<void> dispose() async {
    for (final Timer timer in _notifyTimers.values) {
      timer.cancel();
    }
    _notifyTimers.clear();
    for (final Timer timer in _watchdogs.values) {
      timer.cancel();
    }
    _watchdogs.clear();
    for (final Timer timer in _retryTimers.values) {
      timer.cancel();
    }
    _retryTimers.clear();
    _retryWaiting.clear();
    _pageRetries.clear();
    _lastActivity.clear();
    _downloader.removeTaskQueue(_queue);
    await _runtimeStream.close();
    runtime.dispose();
  }
}

class _TaskMeta {
  const _TaskMeta({
    required this.mangaId,
    required this.chapter,
    required this.index,
  });

  final String mangaId;
  final double chapter;
  final int index;
}
