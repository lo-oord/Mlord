import 'dart:async';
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
  static const Duration _stallTimeout = Duration(seconds: 30);
  static const Duration _watchdogTick = Duration(seconds: 5);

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
  int _attempt = 0;

  bool _started = false;
  final Completer<void> _pluginReady = Completer<void>();
  Future<void>? _startFuture;
  bool _requiresWifi = false;
  bool _notifications = true;
  int _chaptersAtOnce = 2;
  VoidCallback? onNotificationTap;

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
    if (_started) {
      final Future<void>? existing = _startFuture;
      if (existing != null) await existing;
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
    await _adoptPersistedTasks();
  }

  DownloadNotifications? _notifier;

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

  /// Tasks that survived a kill are already on disk. Count their files as done
  /// and enqueue the rest.
  Future<void> _adoptPersistedTasks() async {
    final DownloadSnapshot snapshot = await _store.snapshot();
    for (final DownloadJob job in snapshot.jobs) {
      // A job the user paused stays paused after a restart.
      if (!job.state.isActive || job.state == DownloadState.paused) continue;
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
      if (page.bytes > 0) continue;
      final File file = File(page.path);
      if (!await file.exists()) continue;
      final int size = await file.length();
      if (size == 0) {
        await file.delete();
        continue;
      }
      await _store.markPageDone(mangaId, chapter, page.index, size);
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
    await _reconcileChapterFiles(mangaId, chapter);
    final List<DownloadPageRow> pages = await _store.queuedPages(
      mangaId,
      chapter,
    );
    if (pages.isEmpty) {
      await _completeChapter(jobId, mangaId, chapter);
      return;
    }
    final String group = groupOf(jobId);
    if (_registeredGroups.add(group)) {
      // Callbacks are keyed by group, so each job group must register once.
      _downloader.registerCallbacks(
        group: group,
        taskStatusCallback: _onStatus,
        taskProgressCallback: _onProgress,
      );
    }
    final Set<String> flight = _inFlight.putIfAbsent(jobId, () => <String>{});
    final int attempt = ++_attempt;
    final String sourceId = MangaRef.fromKey(mangaId).sourceId;
    final Map<String, String> headers =
        headersOf?.call(sourceId) ?? const <String, String>{};
    for (final DownloadPageRow page in pages) {
      final String taskId =
          '${_taskId(mangaId, chapter, page.index)}_$attempt';
      if (flight.contains(taskId)) continue;
      final String folder = _folderOf(mangaId, chapter);
      final String filename = _filenameOf(page.url, page.index);
      final DownloadTask task = DownloadTask(
        taskId: taskId,
        url: page.url,
        filename: filename,
        directory: folder,
        baseDirectory: BaseDirectory.applicationSupport,
        group: group,
        updates: Updates.statusAndProgress,
        retries: 3,
        allowPause: true,
        requiresWiFi: _requiresWifi,
        headers: headers.isEmpty ? null : headers,
        metaData: '$mangaId|${formatChapterNumber(chapter)}|${page.index}',
        displayName: title,
        // This class draws the notifications, so the plugin one would double
        // them and it has no large icon support.
        notificationConfig: null,
      );
      _queue.add(task);
      flight.add(taskId);
    }
  }

  // ============================== Events ==============================

  Future<void> _onStatus(TaskStatusUpdate update) async {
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
        final int size = await _sizeOf(task, meta);
        await _store.markPageDone(meta.mangaId, meta.chapter, meta.index, size);
        _speedByJob[jobId] = 0;
        await _afterPage(jobId, meta);
      case TaskStatus.failed || TaskStatus.notFound:
        flight?.remove(task.taskId);
        await _store.markPageFailed(meta.mangaId, meta.chapter, meta.index);
        _speedByJob[jobId] = 0;
        await _afterPage(jobId, meta);
      case TaskStatus.canceled:
        flight?.remove(task.taskId);
      case TaskStatus.paused ||
          TaskStatus.enqueued ||
          TaskStatus.waitingToRetry:
        break;
      case TaskStatus.running:
        break;
    }
    _publishRuntime(jobId);
    _scheduleNotify(jobId);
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
    await _failStuckJob(jobId);
  }

  Future<void> _failStuckJob(String jobId) async {
    if (!_watchdogs.containsKey(jobId)) return;
    _cancelWatchdog(jobId);
    final Map<String, Object?>? row = await _store.job(jobId);
    if (row == null) return;
    final DownloadState state = DownloadState.values.firstWhere(
      (DownloadState value) => value.name == row['state'],
      orElse: () => DownloadState.queued,
    );
    if (state != DownloadState.running) return;
    await _downloader.cancelAll(group: groupOf(jobId));
    _queue.removeTasksWithGroup(groupOf(jobId));
    _inFlight.remove(jobId);
    _speedByJob.remove(jobId);
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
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
      await pump(jobId);
    }
  }

  Future<void> _failChapterIfStuck(String jobId, _TaskMeta meta) async {
    final List<DownloadPageRow> pages = await _store.pagesOfChapter(
      meta.mangaId,
      meta.chapter,
    );
    final Set<String> flight = _inFlight[jobId] ?? <String>{};
    // Only a task that is still in flight keeps the chapter open. Pages
    // already on disk are not a reason to wait.
    final bool waiting = pages.any((DownloadPageRow page) {
      final String prefix = _taskId(meta.mangaId, meta.chapter, page.index);
      return flight.any((String id) => id.startsWith(prefix));
    });
    if (waiting) return;
    await _store.setChapterState(
      meta.mangaId,
      meta.chapter,
      ChapterDownloadState.failed,
    );
    await pump(jobId);
  }

  // ============================== Pump ==============================

  Future<void> pump(String jobId) async {
    if (!_started) return;
    if (!_pluginReady.isCompleted) await _pluginReady.future;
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
    _armWatchdog(jobId);

    List<DownloadChapter> chapters = await _store.activeChapters(jobId);
    int running = chapters
        .where((DownloadChapter c) => c.state == ChapterDownloadState.running)
        .length;
    _inFlight[jobId] ??= <String>{};

    while (running < _chaptersAtOnce) {
      final DownloadChapter? next = await _store.startNextChapter(jobId);
      if (next == null) break;
      await enqueueChapter(
        jobId: jobId,
        mangaId: next.mangaId,
        chapter: next.number,
        title: row['title']! as String,
      );
      running++;
      chapters = await _store.activeChapters(jobId);
    }

    if (chapters.isEmpty) await _finishJob(jobId);
    _scheduleNotify(jobId);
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
    await pump(jobId);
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
    _inFlight.remove(jobId);
    _speedByJob.remove(jobId);
    _notifyTimers.remove(jobId)?.cancel();
    _publishRuntime(jobId);
    await _showResult(jobId, allDone: allDone, chapters: chapters);
  }

  // ============================== Control ==============================

  Future<void> pause(String jobId) async {
    await _downloader.pauseAll(group: groupOf(jobId));
    _cancelWatchdog(jobId);
    await _store.setJobState(jobId, DownloadState.paused);
    _scheduleNotify(jobId);
  }

  Future<void> resume(String jobId) async {
    await _store.setJobState(jobId, DownloadState.queued);
    await _downloader.resumeAll(group: groupOf(jobId));
    await pump(jobId);
  }

  Future<void> cancel(String jobId) async {
    await _downloader.cancelAll(group: groupOf(jobId));
    _queue.removeTasksWithGroup(groupOf(jobId));
    _cancelWatchdog(jobId);
    _inFlight.remove(jobId);
    _speedByJob.remove(jobId);
    _notifyTimers.remove(jobId)?.cancel();
    await _store.setJobState(jobId, DownloadState.canceled);
    await _notifier?.cancel(jobId);
    _publishRuntime(jobId);
  }

  Future<void> retry(String jobId) async {
    final List<DownloadChapter> chapters = await _store.chaptersOfJob(jobId);
    for (final DownloadChapter chapter in chapters) {
      if (chapter.state == ChapterDownloadState.failed) {
        await _store.resetFailedPages(chapter.mangaId, chapter.number);
        await _store.setChapterState(
          chapter.mangaId,
          chapter.number,
          ChapterDownloadState.queued,
        );
      }
    }
    await _store.setJobState(jobId, DownloadState.queued);
    await pump(jobId);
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
      if (!job.state.isActive) {
        await _store.setJobState(job.id, DownloadState.queued);
      }
      await pump(job.id);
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
    final List<String> parts = task.metaData.split('|');
    return _TaskMeta(
      mangaId: parts.first,
      chapter: double.tryParse(parts.length > 1 ? parts[1] : '') ?? 0,
      index: int.tryParse(parts.length > 2 ? parts[2] : '') ?? 0,
    );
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
