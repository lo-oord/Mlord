import 'dart:io';

import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../../core/domain/source_ref.dart';
import '../../../core/utils/format.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../reader/domain/reader_page.dart';
import '../../reader/domain/reader_repository.dart';
import '../domain/download_models.dart';
import 'download_engine.dart';
import 'download_store.dart';

/// The three notification texts of one job, already localized.
class DownloadLabels {
  const DownloadLabels({
    required this.running,
    required this.complete,
    required this.error,
    this.pause = '',
    this.resume = '',
    this.cancel = '',
    this.chapterTemplate = '',
  });

  /// Template with `{done}`, `{total}` and `{percent}` placeholders.
  final String running;
  final String complete;
  final String error;
  final String pause;
  final String resume;
  final String cancel;

  /// Template with a `{chapter}` placeholder.
  final String chapterTemplate;
}

/// Result of one download request, used by the toast messages.
class EnqueueOutcome {
  const EnqueueOutcome({
    this.added = 0,
    this.skipped = 0,
    this.failed = 0,
    this.busy = false,
    this.noSpace = false,
    this.jobId,
    this.error,
    this.failedChapters = const <double>{},
  });

  final int added;
  final int skipped;
  final int failed;
  final bool busy;
  final bool noSpace;
  final String? jobId;
  final String? error;
  final Set<double> failedChapters;

  bool get anythingAdded => added > 0;
}

/// Turns a chapter selection into one job, and keeps the queue in order.
class DownloadManager {
  DownloadManager({
    required this.store,
    required this.engine,
    required this.sourceOf,
    this.headersOf,
  });

  final DownloadStore store;
  final DownloadEngine engine;

  /// Resolves any registered source by id, even when it is disabled.
  final ReaderRepository Function(String sourceId) sourceOf;

  /// Image headers of the source, used for the cover too.
  final Map<String, String> Function(String sourceId)? headersOf;

  static const int _minFreeBytes = 200 * 1024 * 1024;

  final Set<String> _locks = <String>{};
  bool _online = true;
  bool _metered = false;
  bool _wifiOnly = false;

  void configure({required bool wifiOnly}) => _wifiOnly = wifiOnly;

  Future<void> setConnectivity({
    required bool online,
    required bool metered,
  }) async {
    _online = online;
    _metered = metered;
    final bool blocked = !online || (wifiOnly && metered);
    final DownloadSnapshot snapshot = await store.snapshot();
    for (final DownloadJob job in snapshot.jobs) {
      if (!job.state.isActive) continue;
      if (blocked) {
        if (job.state == DownloadState.running ||
            job.state == DownloadState.queued) {
          await engine.pause(job.id);
          await store.setJobState(job.id, DownloadState.waitingNetwork);
        }
      } else if (job.state == DownloadState.waitingNetwork) {
        await engine.resume(job.id);
      }
    }
  }

  bool get wifiOnly => _wifiOnly;

  bool get canDownloadNow => _online && !(wifiOnly && _metered);

  /// Adds [chapters] of [details] to the queue. Skips finished chapters and
  /// chapters already in the queue, and merges into the open job.
  Future<EnqueueOutcome> enqueue({
    required MangaDetails details,
    required List<MangaChapter> chapters,
    required DownloadLabels labels,
    String sourceId = '',
  }) async {
    final String workKey = mangaKey(sourceId, details.id);
    final ReaderRepository source = sourceOf(sourceId);
    if (_locks.contains(workKey)) {
      return const EnqueueOutcome(busy: true);
    }
    _locks.add(workKey);
    try {
      await engine.ensureReady();
      final Set<double> downloaded = await store.downloadedChapters(workKey);
      final Set<double> inWork = await store.chaptersInWork(workKey);
      final List<MangaChapter> wanted = <MangaChapter>[];
      int skipped = 0;
      for (final MangaChapter chapter in chapters) {
        if (downloaded.contains(chapter.number) ||
            inWork.contains(chapter.number)) {
          skipped++;
          continue;
        }
        wanted.add(chapter);
      }
      if (wanted.isEmpty) {
        return EnqueueOutcome(skipped: skipped);
      }

      final String? storageError = await _storageError();
      if (storageError != null) {
        return EnqueueOutcome(
          failed: wanted.length,
          error: storageError,
          failedChapters: <double>{
            for (final MangaChapter chapter in wanted) chapter.number,
          },
        );
      }

      final double? freeMb = await DiskSpacePlus().getFreeDiskSpace;
      if (freeMb != null && freeMb * 1024 * 1024 < _minFreeBytes) {
        return const EnqueueOutcome(noSpace: true);
      }

      wanted.sort((MangaChapter a, MangaChapter b) =>
          a.number.compareTo(b.number));
      final Map<MangaChapter, List<ReaderPage>> fetched =
          <MangaChapter, List<ReaderPage>>{};
      final Set<double> failedChapters = <double>{};
      String? firstError;
      for (final MangaChapter chapter in wanted) {
        try {
          // Always fetch a fresh page list at the start of the attempt.
          final List<ReaderPage> pages = await _fetchPages(
            source,
            details.id,
            chapter.number,
          );
          if (pages.isEmpty) {
            firstError ??= 'empty page list';
            failedChapters.add(chapter.number);
            continue;
          }
          fetched[chapter] = pages;
        } on Object catch (error) {
          firstError ??= '$error';
          failedChapters.add(chapter.number);
        }
      }
      final int failed = failedChapters.length;
      if (fetched.isEmpty) {
        return EnqueueOutcome(
          skipped: skipped,
          failed: failed,
          error: firstError,
          failedChapters: failedChapters,
        );
      }

      final String coverPath = await _saveCover(details, sourceId);
      await store.saveManga(
        _withLocalCover(details, coverPath),
        sourceId,
        coverPath: coverPath,
      );

      final Map<String, Object?>? open = await store.activeJob(workKey);
      final String jobId =
          open?['id'] as String? ??
          await store.createJob(
            mangaId: workKey,
            title: details.title,
            coverPath: coverPath,
            notifRunning:
                '${labels.running} • '
                '${labels.chapterTemplate}',
            notifComplete: labels.complete,
            notifError: labels.error,
            notifPause: labels.pause,
            notifResume: labels.resume,
            notifCancel: labels.cancel,
          );

      int added = 0;
      for (final MapEntry<MangaChapter, List<ReaderPage>> entry
          in fetched.entries) {
        final MangaChapter chapter = entry.key;
        final List<ReaderPage> pages = entry.value;
        final List<DownloadPageRow> rows = _pageRowsFor(
          workKey,
          chapter.number,
          pages,
        );
        await store.addChapter(
          jobId: jobId,
          mangaId: workKey,
          number: chapter.number,
          title: chapter.title,
          pageCount: rows.length,
          pages: rows,
        );
        added++;
      }

      if (added == 0) {
        await store.deleteJob(jobId);
        return EnqueueOutcome(
          skipped: skipped,
          failed: failed,
          error: firstError,
          failedChapters: failedChapters,
        );
      }

      await store.setJobState(jobId, DownloadState.queued);
      if (canDownloadNow) {
        await engine.pump(jobId);
      } else {
        await store.setJobState(jobId, DownloadState.waitingNetwork);
      }
      return EnqueueOutcome(
        added: added,
        skipped: skipped,
        failed: failed,
        jobId: jobId,
        error: firstError,
        failedChapters: failedChapters,
      );
    } finally {
      _locks.remove(workKey);
    }
  }

  static const Duration _pagesTimeout = Duration(seconds: 20);
  static const int _pagesAttempts = 3;

  /// Fetches the page list with a clear timeout and automatic retries, so a
  /// cold start or a transient connection error never fails the first try.
  Future<List<ReaderPage>> _fetchPages(
    ReaderRepository source,
    String mangaId,
    double chapter,
  ) async {
    Object? lastError;
    for (int attempt = 0; attempt < _pagesAttempts; attempt++) {
      try {
        final List<ReaderPage> pages = await source
            .getPages(mangaId, chapter)
            .timeout(_pagesTimeout);
        if (pages.isNotEmpty) return pages;
        lastError = 'empty page list';
      } on Object catch (error) {
        lastError = error;
      }
      if (attempt < _pagesAttempts - 1) {
        await Future<void>.delayed(
          Duration(milliseconds: 500 * (1 << attempt)),
        );
      }
    }
    throw lastError ?? 'empty page list';
  }

  Future<void> _refreshFailedPages(DownloadJob job) async {
    final MangaRef ref = MangaRef.fromKey(job.mangaId);
    final ReaderRepository source = sourceOf(ref.sourceId);
    final List<DownloadChapter> chapters = await store.chaptersOfJob(job.id);
    for (final DownloadChapter chapter in chapters) {
      if (chapter.state != ChapterDownloadState.failed) continue;
      await _refreshChapterPages(job.mangaId, chapter.number, source: source);
    }
  }

  Future<void> _refreshChapterPages(
    String mangaId,
    double number, {
    ReaderRepository? source,
  }) async {
    final MangaRef ref = MangaRef.fromKey(mangaId);
    final ReaderRepository repo = source ?? sourceOf(ref.sourceId);
    try {
      final List<ReaderPage> pages = await _fetchPages(
        repo,
        ref.mangaId,
        number,
      );
      await store.refreshChapterPages(
        mangaId: mangaId,
        chapter: number,
        pages: _pageRowsFor(mangaId, number, pages),
      );
    } on Object {
      // A retry keeps the stored page URLs when the new list cannot be fetched.
    }
  }

  List<DownloadPageRow> _pageRowsFor(
    String mangaId,
    double chapter,
    List<ReaderPage> pages,
  ) {
    return <DownloadPageRow>[
      for (int index = 0; index < pages.length; index++)
        DownloadPageRow(
          mangaId: mangaId,
          chapter: chapter,
          index: index,
          url: pages[index].url,
          path: _pagePath(mangaId, chapter, index, pages[index].url),
          bytes: 0,
        ),
    ];
  }

  /// Checks that the save folder exists and can be written to.
  Future<String?> _storageError() async {
    try {
      final Directory root = store.root;
      if (!await root.exists()) await root.create(recursive: true);
      final File probe = File(p.join(root.path, '.mlord_write_probe'));
      await probe.writeAsString('ok', flush: true);
      await probe.delete();
      return null;
    } on Object catch (error) {
      return 'storage not writable: $error';
    }
  }

  Future<void> pause(DownloadJob job) => engine.pause(job.id);

  Future<void> resume(DownloadJob job) async {
    if (!canDownloadNow) {
      await store.setJobState(job.id, DownloadState.waitingNetwork);
      return;
    }
    await engine.resume(job.id);
  }

  Future<void> cancel(DownloadJob job) async {
    await engine.cancel(job.id);
    final List<DownloadChapter> chapters = await store.chaptersOfJob(job.id);
    await store.deleteJob(job.id);
    for (final DownloadChapter chapter in chapters) {
      if (chapter.state != ChapterDownloadState.completed) {
        await _deleteChapterFiles(job.mangaId, chapter.number);
      }
    }
  }

  Future<void> retry(DownloadJob job) async {
    if (!canDownloadNow) {
      await store.setJobState(job.id, DownloadState.waitingNetwork);
      return;
    }
    await _refreshFailedPages(job);
    await engine.retry(job.id);
  }

  Future<void> moveToFront(DownloadJob job) async {
    await store.setJobState(job.id, DownloadState.queued);
    if (canDownloadNow) await engine.pump(job.id);
  }

  /// Retries one failed or partial chapter from the pages on disk.
  Future<void> retryChapter(String mangaId, double number) async {
    await _refreshChapterPages(mangaId, number);
    await engine.retryChapter(mangaId, number);
  }

  Future<void> deleteChapter(String mangaId, double number) async {
    final DownloadSnapshot snapshot = await store.snapshot();
    for (final DownloadJob job in snapshot.jobs) {
      if (job.mangaId == mangaId && job.state.isActive) {
        await engine.cancel(job.id);
        await store.deleteJob(job.id);
      }
    }
    await store.deleteChapter(mangaId, number);
    await _deleteChapterFiles(mangaId, number);
  }

  Future<void> deleteManga(String mangaId) async {
    final DownloadSnapshot snapshot = await store.snapshot();
    for (final DownloadJob job in snapshot.jobs) {
      if (job.mangaId == mangaId && job.state.isActive) {
        await engine.cancel(job.id);
      }
    }
    await store.deleteManga(mangaId);
    await _deleteMangaFiles(mangaId);
  }

  /// Deletes every downloaded chapter of the selected works. Active jobs are
  /// cancelled before their files are removed.
  Future<void> deleteMangas(Iterable<String> mangaIds) async {
    for (final String mangaId in mangaIds.toList(growable: false)) {
      await deleteManga(mangaId);
    }
  }

  Future<void> deleteAllFinished() async {
    final List<String> paths = await store.deleteAllFinished();
    for (final String path in paths) {
      final File file = File(path);
      if (await file.exists()) {
        await file.delete();
        continue;
      }
      // A directory entry is the cover folder of one work. Its files are
      // removed below, so running jobs keep their covers.
      final Directory folder = Directory(path);
      if (await folder.exists()) {
        await for (final FileSystemEntity entity in folder.list()) {
          if (entity is File && p.basename(entity.path).startsWith('notif_')) {
            continue;
          }
          if (entity is File) await entity.delete();
        }
      }
    }
  }

  // ============================== Files ==============================

  Future<String> _saveCover(MangaDetails details, String sourceId) async {
    final String workKey = mangaKey(sourceId, details.id);
    final String existing = await store.coverOf(workKey) ?? '';
    if (existing.isNotEmpty && await File(existing).exists()) return existing;
    if (details.coverUrl.isEmpty || _isLocal(details.coverUrl)) return existing;
    final Directory folder = Directory(p.join(store.root.path, 'covers'));
    if (!await folder.exists()) await folder.create(recursive: true);
    String ext = p.extension(Uri.tryParse(details.coverUrl)?.path ?? '');
    if (ext.isEmpty || ext.length > 5) ext = '.jpg';
    final File target = File(
      p.join(folder.path, '${_safe(workKey)}$ext'),
    );
    final File temp = File('${target.path}.part');
    try {
      final Map<String, String> headers =
          headersOf?.call(sourceId) ?? const <String, String>{};
      final http.Response response = await http
          .get(Uri.parse(details.coverUrl), headers: headers)
          .timeout(const Duration(seconds: 40));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        return existing;
      }
      await temp.writeAsBytes(response.bodyBytes, flush: true);
      await temp.rename(target.path);
      return target.path;
    } on Object {
      if (await temp.exists()) await temp.delete();
      return existing;
    }
  }

  MangaDetails _withLocalCover(MangaDetails details, String coverPath) {
    if (coverPath.isEmpty) return details;
    return MangaDetails(
      id: details.id,
      title: details.title,
      alternativeTitle: details.alternativeTitle,
      coverUrl: coverPath,
      backgroundUrl: coverPath,
      rating: details.rating,
      releaseYear: details.releaseYear,
      status: details.status,
      genres: details.genres,
      description: details.description,
      author: details.author,
      artist: details.artist,
      publisher: details.publisher,
      chapters: details.chapters,
    );
  }

  Future<void> _deleteChapterFiles(String mangaId, double number) async {
    final Directory folder = Directory(
      p.join(
        store.root.path,
        'images',
        _safe(mangaId),
        formatChapterNumber(number),
      ),
    );
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  Future<void> _deleteMangaFiles(String mangaId) async {
    final Directory folder = Directory(
      p.join(store.root.path, 'images', _safe(mangaId)),
    );
    if (await folder.exists()) await folder.delete(recursive: true);
    final Directory covers = Directory(p.join(store.root.path, 'covers'));
    if (!await covers.exists()) return;
    await for (final FileSystemEntity entity in covers.list()) {
      if (entity is File &&
          p.basename(entity.path).startsWith(_safe(mangaId))) {
        await entity.delete();
      }
    }
  }

  String _pagePath(String mangaId, double chapter, int index, String url) {
    String ext = p.extension(Uri.tryParse(url)?.path ?? '').replaceAll('.', '');
    if (ext == 'jpeg') ext = 'jpg';
    if (ext.isEmpty || ext.length > 5) ext = 'jpg';
    return p.join(
      store.root.path,
      'images',
      _safe(mangaId),
      formatChapterNumber(chapter),
      'page_${index.toString().padLeft(3, '0')}.$ext',
    );
  }

  bool _isLocal(String value) => value.startsWith('/');

  String _safe(String value) =>
      value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
}
