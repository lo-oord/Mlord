import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../core/domain/source_ref.dart';
import '../../../core/utils/format.dart';
import '../domain/download_models.dart';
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

  bool _started = false;
  bool _requiresWifi = false;
  bool _notifications = true;
  int _chaptersAtOnce = 2;
  VoidCallback? onNotificationTap;

  bool get requiresWifi => _requiresWifi;

  Future<void> start({
    required bool requiresWifi,
    required int chaptersAtOnce,
    bool notifications = true,
    VoidCallback? onTap,
  }) async {
    _requiresWifi = requiresWifi;
    _notifications = notifications;
    _chaptersAtOnce = chaptersAtOnce.clamp(1, 2);
    onNotificationTap = onTap;
    if (_started) return;
    _started = true;

    _queue
      ..maxConcurrent = _maxPagesAtOnce
      ..maxConcurrentByHost = _maxPagesAtOnce;
    _downloader.taskQueues.add(_queue);
    // No group filter: every job has its own group, and all of them must
    // reach the same callbacks.
    _downloader.registerCallbacks(
      taskStatusCallback: _onStatus,
      taskProgressCallback: _onProgress,
      taskNotificationTapCallback: (Task task, NotificationType type) {
        onNotificationTap?.call();
      },
    );
    await _adoptPersistedTasks();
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

  /// Tasks that survived a kill are already on disk. Count their files as done
  /// and enqueue the rest.
  Future<void> _adoptPersistedTasks() async {
    final DownloadSnapshot snapshot = await _store.snapshot();
    for (final DownloadJob job in snapshot.jobs) {
      if (!job.state.isActive) continue;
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
    required String notifRunning,
    required String notifComplete,
    required String notifError,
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
    final TaskNotificationConfig notification = TaskNotificationConfig(
      taskOrGroup: group,
      running: TaskNotification(title, notifRunning),
      complete: TaskNotification(title, notifComplete),
      error: TaskNotification(title, notifError),
      paused: TaskNotification(title, notifComplete),
      canceled: TaskNotification(title, notifError),
      progressBar: true,
      groupNotificationId: group,
    );
    final Set<String> flight = _inFlight.putIfAbsent(jobId, () => <String>{});
    for (final DownloadPageRow page in pages) {
      final String taskId = _taskId(mangaId, chapter, page.index);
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
        headers: headersOf?.call(MangaRef.fromKey(mangaId).sourceId),
        metaData: '$mangaId|${formatChapterNumber(chapter)}|${page.index}',
        displayName: title,
        notificationConfig: _notifications ? notification : null,
      );
      final bool added = await _downloader.enqueue(task);
      if (added) flight.add(taskId);
    }
  }

  // ============================== Events ==============================

  Future<void> _onStatus(TaskStatusUpdate update) async {
    final Task task = update.task;
    if (task is! DownloadTask) return;
    final _TaskMeta meta = _metaOf(task);
    final String? jobId = _jobIdOf(task.group);
    if (jobId == null) return;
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
  }

  void _onProgress(TaskProgressUpdate update) {
    final String? jobId = _jobIdOf(update.task.group);
    if (jobId == null) return;
    final double speedMb = update.hasNetworkSpeed ? update.networkSpeed : 0;
    _speedByJob[jobId] =
        (_speedByJob[jobId] ?? 0) + (speedMb * 1024 * 1024).round();
    _publishRuntime(jobId);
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
    final bool waiting = pages.any((DownloadPageRow page) {
      final String id = _taskId(meta.mangaId, meta.chapter, page.index);
      return flight.contains(id) || page.bytes > 0;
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
        state == DownloadState.waitingNetwork) {
      state = DownloadState.running;
      await _store.setJobState(jobId, state);
    }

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
        notifRunning: row['notif_running'] as String? ?? '',
        notifComplete: row['notif_complete'] as String? ?? '',
        notifError: row['notif_error'] as String? ?? '',
      );
      running++;
      chapters = await _store.activeChapters(jobId);
    }

    if (chapters.isEmpty) await _finishJob(jobId);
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
    _inFlight.remove(jobId);
    _speedByJob.remove(jobId);
    _publishRuntime(jobId);
  }

  // ============================== Control ==============================

  Future<void> pause(String jobId) async {
    await _downloader.pauseAll(group: groupOf(jobId));
    await _store.setJobState(jobId, DownloadState.paused);
  }

  Future<void> resume(String jobId) async {
    await _store.setJobState(jobId, DownloadState.queued);
    await _downloader.resumeAll(group: groupOf(jobId));
    await pump(jobId);
  }

  Future<void> cancel(String jobId) async {
    await _downloader.cancelAll(group: groupOf(jobId));
    _inFlight.remove(jobId);
    _speedByJob.remove(jobId);
    await _store.setJobState(jobId, DownloadState.canceled);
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
