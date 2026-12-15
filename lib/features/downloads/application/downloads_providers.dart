import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/app_router.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../sources/application/source_registry.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../../sources/domain/manga_source.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../../../core/domain/source_ref.dart';
import '../data/download_engine.dart';
import '../../../core/storage/preferences_provider.dart';
import '../data/download_notifications.dart';
import '../data/download_permission_store.dart';
import '../data/download_manager.dart';
import '../data/download_store.dart';
import '../domain/download_models.dart';

/// Opened once in `main` so every screen can read it synchronously.
final Provider<DownloadStore> downloadStoreProvider = Provider<DownloadStore>(
  (Ref ref) => throw UnimplementedError('DownloadStore is not initialized'),
);

final Provider<DownloadPermissionStore> downloadPermissionStoreProvider =
    Provider<DownloadPermissionStore>(
      (Ref ref) => DownloadPermissionStore(ref.watch(sharedPreferencesProvider)),
    );

/// One system notification source for the whole app.
final Provider<DownloadNotifications> downloadNotificationsProvider =
    Provider<DownloadNotifications>((Ref ref) {
      final DownloadNotifications notifications = DownloadNotifications();
      ref.onDispose(notifications.cancelAll);
      return notifications;
    });

MangaSource? _sourceFor(Ref ref, String sourceId) {
  final SourceRegistry registry = ref.read(sourceRegistryProvider);
  if (sourceId.isNotEmpty) {
    final MangaSource? exact = registry.byId(sourceId);
    if (exact != null) return exact;
  }
  return registry.all.isEmpty ? null : registry.all.first;
}

final Provider<DownloadEngine> downloadEngineProvider =
    Provider<DownloadEngine>((Ref ref) {
      final DownloadEngine engine = DownloadEngine(
        ref.watch(downloadStoreProvider),
        headersOf: (String sourceId) =>
            _sourceFor(ref, sourceId)?.imageHeaders ?? const <String, String>{},
      );
      ref.onDispose(engine.dispose);
      return engine;
    });

final Provider<DownloadManager> downloadManagerProvider =
    Provider<DownloadManager>((Ref ref) {
      return DownloadManager(
        store: ref.watch(downloadStoreProvider),
        engine: ref.watch(downloadEngineProvider),
        sourceOf: (String sourceId) =>
            _sourceFor(ref, sourceId) ?? const EmptyReaderRepository(),
        headersOf: (String sourceId) =>
            _sourceFor(ref, sourceId)?.imageHeaders ?? const <String, String>{},
      );
    });

class DownloadSnapshotNotifier extends AsyncNotifier<DownloadSnapshot> {
  @override
  Future<DownloadSnapshot> build() async {
    final DownloadStore store = ref.watch(downloadStoreProvider);
    final StreamSubscription<DownloadSnapshot> subscription = store.stream
        .listen((DownloadSnapshot snapshot) {
          ref
              .read(chapterDownloadOverridesProvider.notifier)
              .removeWhere(
                ((String, double) key) =>
                    _chapterInfoOf(snapshot, key).status !=
                    ChapterDownloadStatus.none,
              );
          state = AsyncData<DownloadSnapshot>(snapshot);
        });
    ref.onDispose(subscription.cancel);
    return store.snapshot();
  }
}

final AsyncNotifierProvider<DownloadSnapshotNotifier, DownloadSnapshot>
downloadSnapshotProvider =
    AsyncNotifierProvider<DownloadSnapshotNotifier, DownloadSnapshot>(
      DownloadSnapshotNotifier.new,
    );

/// Live speed of the running jobs, keyed by job id.
final StreamProvider<Map<String, JobRuntime>> downloadRuntimeProvider =
    StreamProvider<Map<String, JobRuntime>>((Ref ref) {
      final DownloadEngine engine = ref.watch(downloadEngineProvider);
      return engine.runtimeStream;
    });

final Provider<List<DownloadJob>> activeDownloadJobsProvider =
    Provider<List<DownloadJob>>((Ref ref) {
      final List<DownloadJob> jobs =
          ref.watch(downloadSnapshotProvider).value?.jobs ??
          const <DownloadJob>[];
      return jobs
          .where(
            (DownloadJob job) =>
                job.state.isActive ||
                job.state == DownloadState.failed ||
                job.state == DownloadState.partial,
          )
          .toList(growable: false);
    });

final Provider<List<DownloadedManga>> downloadedMangasProvider =
    Provider<List<DownloadedManga>>((Ref ref) {
      return ref.watch(downloadSnapshotProvider).value?.downloaded ??
          const <DownloadedManga>[];
    });

final Provider<int> downloadsTotalBytesProvider = Provider<int>((Ref ref) {
  return ref.watch(downloadSnapshotProvider).value?.totalBytes ?? 0;
});

final FutureProvider<int> freeDiskBytesProvider = FutureProvider<int>((
  Ref ref,
) async {
  try {
    final double? free = await DiskSpacePlus().getFreeDiskSpace;
    return ((free ?? 0) * 1024 * 1024).round();
  } on Object {
    return 0;
  }
});

final downloadedChaptersProvider = FutureProvider.family<Set<double>, String>((
  Ref ref,
  String mangaId,
) async {
  ref.watch(downloadSnapshotProvider);
  return ref.watch(downloadStoreProvider).downloadedChapters(mangaId);
});

final downloadingChaptersProvider = FutureProvider.family<Set<double>, String>((
  Ref ref,
  String mangaId,
) async {
  ref.watch(downloadSnapshotProvider);
  return ref.watch(downloadStoreProvider).chaptersInWork(mangaId);
});

final chapterBytesProvider =
    FutureProvider.family<(int, int), (String, double)>((
      Ref ref,
      (String, double) key,
    ) async {
      ref.watch(downloadSnapshotProvider);
      return ref.watch(downloadStoreProvider).chapterBytes(key.$1, key.$2);
    });

/// A download job that is still open for this work, if any.
final jobForMangaProvider = Provider.family<DownloadJob?, String>((
  Ref ref,
  String mangaId,
) {
  final DownloadSnapshot? snapshot = ref.watch(downloadSnapshotProvider).value;
  if (snapshot == null) return null;
  for (final DownloadJob job in snapshot.jobs) {
    if (job.mangaId == mangaId && job.state.isActive) return job;
  }
  return null;
});

/// Details of a downloaded work, with local covers and only downloaded
/// chapters. Used by the offline screen.
final downloadedDetailsProvider = FutureProvider.family<MangaDetails?, String>((
  Ref ref,
  String mangaId,
) async {
  ref.watch(downloadSnapshotProvider);
  final DownloadStore store = ref.watch(downloadStoreProvider);
  final MangaDetails? details = await store.readManga(mangaId);
  if (details == null) return null;
  final Set<double> chapters = await store.downloadedChapters(mangaId);
  final String cover = await store.coverOf(mangaId) ?? '';
  final List<MangaChapter> kept = details.chapters
      .where((MangaChapter c) => chapters.contains(c.number))
      .toList(growable: false);
  return MangaDetails(
    id: details.id,
    title: details.title,
    alternativeTitle: details.alternativeTitle,
    coverUrl: cover.isEmpty ? details.coverUrl : cover,
    backgroundUrl: cover.isEmpty ? details.backgroundUrl : cover,
    rating: details.rating,
    releaseYear: details.releaseYear,
    status: details.status,
    genres: details.genres,
    description: details.description,
    author: details.author,
    artist: details.artist,
    publisher: details.publisher,
    chapters: kept,
  );
});

/// The full saved record, before the chapter list is limited to this device.
final storedMangaProvider = FutureProvider.family<MangaDetails?, String>((
  Ref ref,
  String mangaId,
) async {
  ref.watch(downloadSnapshotProvider);
  return ref.watch(downloadStoreProvider).readManga(mangaId);
});

/// Local page files of one chapter, or null when the chapter is not complete.
final localPagesProvider =
    FutureProvider.family<List<String>?, (String, double)>((
      Ref ref,
      (String, double) key,
    ) async {
      ref.watch(downloadSnapshotProvider);
      final DownloadStore store = ref.watch(downloadStoreProvider);
      final List<DownloadPageRow> pages = await store.pagesOfChapter(
        key.$1,
        key.$2,
      );
      if (pages.isEmpty) return null;
      for (final DownloadPageRow page in pages) {
        if (!await File(page.path).exists()) return null;
      }
      return <String>[for (final DownloadPageRow page in pages) page.path];
    });

DownloadLabels downloadLabelsOf(AppLocalizations l10n) => DownloadLabels(
  running: l10n.downloadsNotifyProgress('{done}', '{total}', '{percent}'),
  complete: l10n.downloadsNotifyComplete,
  error: l10n.downloadsNotifyFailed,
  pause: l10n.downloadsNotifyPause,
  resume: l10n.downloadsNotifyResume,
  cancel: l10n.downloadsNotifyCancel,
  chapterTemplate: l10n.downloadsNotifyChapter('{chapter}'),
);

/// State of one chapter as one fixed value, so a tile rebuilds only when its
/// own chapter changes.
enum ChapterDownloadStatus {
  none,
  queued,
  running,
  paused,
  waitingNetwork,
  completed,
  partial,
  failed,
}

class ChapterDownloadInfo {
  const ChapterDownloadInfo({
    this.status = ChapterDownloadStatus.none,
    this.progress = 0,
    this.error,
    this.jobId,
  });

  final ChapterDownloadStatus status;

  /// 0..1 of the chapter, or of the whole job for a single chapter.
  final double progress;
  final String? error;
  final String? jobId;

  bool get isDownloaded => status == ChapterDownloadStatus.completed;

  @override
  bool operator ==(Object other) =>
      other is ChapterDownloadInfo &&
      other.status == status &&
      other.progress == progress &&
      other.error == error &&
      other.jobId == jobId;

  @override
  int get hashCode => Object.hash(status, progress, error, jobId);
}

ChapterDownloadInfo _chapterInfoOf(
  DownloadSnapshot? snapshot,
  (String, double) key,
) {
  if (snapshot == null) return const ChapterDownloadInfo();
  DownloadJob? job;
  DownloadChapter? chapter;
  for (final DownloadJob candidate in snapshot.jobs) {
    if (candidate.mangaId != key.$1) continue;
    for (final DownloadChapter item in candidate.chapters) {
      if (item.number != key.$2) continue;
      // A finished chapter stays saved even when its job is closed.
      if (item.isDone) {
        return ChapterDownloadInfo(
          status: ChapterDownloadStatus.completed,
          progress: 1,
          jobId: candidate.id,
        );
      }
      final bool relevant =
          candidate.state.isActive ||
          candidate.state == DownloadState.failed ||
          candidate.state == DownloadState.partial;
      if (relevant && !(job?.state.isActive ?? false)) {
        job = candidate;
        chapter = item;
      }
      break;
    }
    if (job?.state.isActive ?? false) break;
  }
  if (job == null || chapter == null) return const ChapterDownloadInfo();
  final bool jobFailed =
      job.state == DownloadState.failed || job.state == DownloadState.partial;
  final bool partial = chapter.donePages > 0 &&
      (chapter.state == ChapterDownloadState.failed || jobFailed);
  final ChapterDownloadStatus status;
  if (job.state == DownloadState.paused) {
    status = ChapterDownloadStatus.paused;
  } else if (job.state == DownloadState.waitingNetwork) {
    status = ChapterDownloadStatus.waitingNetwork;
  } else if (jobFailed) {
    status = partial
        ? ChapterDownloadStatus.partial
        : ChapterDownloadStatus.failed;
  } else {
    status = switch (chapter.state) {
      ChapterDownloadState.completed => ChapterDownloadStatus.completed,
      ChapterDownloadState.running => ChapterDownloadStatus.running,
      ChapterDownloadState.queued => ChapterDownloadStatus.queued,
      ChapterDownloadState.failed =>
        partial ? ChapterDownloadStatus.partial : ChapterDownloadStatus.failed,
    };
  }
  final double progress = chapter.pageCount == 0
      ? 0
      : (chapter.donePages / chapter.pageCount).clamp(0.0, 1.0).toDouble();
  return ChapterDownloadInfo(
    status: status,
    progress: progress,
    jobId: job.id,
  );
}

/// Immediate local state set before the network or the database is touched,
/// so a tap on a chapter button changes its icon at once.
class ChapterDownloadOverrides
    extends Notifier<Map<(String, double), ChapterDownloadInfo>> {
  @override
  Map<(String, double), ChapterDownloadInfo> build() =>
      const <(String, double), ChapterDownloadInfo>{};

  void markQueued((String, double) key) {
    if (state[key]?.status == ChapterDownloadStatus.queued) return;
    state = <(String, double), ChapterDownloadInfo>{
      ...state,
      key: const ChapterDownloadInfo(status: ChapterDownloadStatus.queued),
    };
  }

  void markFailed((String, double) key) {
    state = <(String, double), ChapterDownloadInfo>{
      ...state,
      key: const ChapterDownloadInfo(status: ChapterDownloadStatus.failed),
    };
  }

  void remove((String, double) key) {
    if (!state.containsKey(key)) return;
    final Map<(String, double), ChapterDownloadInfo> next =
        Map<(String, double), ChapterDownloadInfo>.of(state)..remove(key);
    state = next;
  }

  void removeWhere(bool Function((String, double) key) test) {
    if (state.isEmpty) return;
    Map<(String, double), ChapterDownloadInfo>? next;
    for (final MapEntry<(String, double), ChapterDownloadInfo> entry
        in state.entries) {
      if (!test(entry.key)) continue;
      next ??= Map<(String, double), ChapterDownloadInfo>.of(state);
      next.remove(entry.key);
    }
    if (next != null) state = next;
  }
}

final chapterDownloadOverridesProvider =
    NotifierProvider<
      ChapterDownloadOverrides,
      Map<(String, double), ChapterDownloadInfo>
    >(ChapterDownloadOverrides.new);

/// Per chapter state with a fixed value. A progress write for one chapter
/// never rebuilds the other chapter tiles.
final chapterDownloadProvider =
    Provider.family<ChapterDownloadInfo, (String, double)>((
      Ref ref,
      (String, double) key,
    ) {
      final ChapterDownloadInfo fromSnapshot = ref.watch(
        downloadSnapshotProvider.select(
          (AsyncValue<DownloadSnapshot> snapshot) =>
              _chapterInfoOf(snapshot.value, key),
        ),
      );
      if (fromSnapshot.status != ChapterDownloadStatus.none) {
        return fromSnapshot;
      }
      final ChapterDownloadInfo? optimistic = ref.watch(
        chapterDownloadOverridesProvider.select(
          (Map<(String, double), ChapterDownloadInfo> overrides) =>
              overrides[key],
        ),
      );
      return optimistic ?? const ChapterDownloadInfo();
    });

/// Starts the background engine once and follows connectivity and settings.
final Provider<void> downloadBootstrapProvider = Provider<void>((Ref ref) {
  final DownloadEngine engine = ref.watch(downloadEngineProvider);
  final DownloadManager manager = ref.watch(downloadManagerProvider);
  final AppSettings settings = ref.read(settingsProvider);
  final DownloadNotifications notifications = ref.watch(
    downloadNotificationsProvider,
  );

  manager.configure(wifiOnly: settings.wifiOnlyImages);
  notifications
    ..onOpenWork = (String payload) {
      final BuildContext? context = rootNavigatorKey.currentContext;
      if (context == null) return;
      if (payload.startsWith('job-')) {
        context.push(AppRoutes.downloads);
        return;
      }
      final MangaRef work = MangaRef.fromKey(payload);
      if (work.mangaId.isEmpty) return;
      context.push(
        AppRoutes.mangaDetail(work.mangaId, source: work.sourceId),
      );
    }
    ..onAction = (String action) => _handleNotificationAction(ref, action);
  unawaited(
    engine.start(
      requiresWifi: settings.wifiOnlyImages,
      chaptersAtOnce: settings.downloadConcurrentChapters,
      notifications: settings.downloadNotifications,
      notifier: notifications,
      onTap: () {
        rootNavigatorKey.currentContext?.push(AppRoutes.downloads);
      },
    ),
  );

  final Connectivity connectivity = Connectivity();
  Future<void> apply(List<ConnectivityResult> results) async {
    final bool online = results.any(
      (ConnectivityResult result) =>
          result != ConnectivityResult.none &&
          result != ConnectivityResult.bluetooth,
    );
    final bool metered = results.contains(ConnectivityResult.mobile);
    await manager.setConnectivity(online: online, metered: metered);
  }

  final StreamSubscription<List<ConnectivityResult>> subscription = connectivity
      .onConnectivityChanged
      .listen(apply);
  unawaited(connectivity.checkConnectivity().then(apply));

  ref.listen<AppSettings>(settingsProvider, (
    AppSettings? previous,
    AppSettings next,
  ) {
    final bool wifi = next.wifiOnlyImages;
    manager.configure(wifiOnly: wifi);
    engine.updateSettings(
      requiresWifi: wifi,
      chaptersAtOnce: next.downloadConcurrentChapters,
      notifications: next.downloadNotifications,
    );
    if (previous?.wifiOnlyImages != next.wifiOnlyImages ||
        previous?.downloadConcurrentChapters !=
            next.downloadConcurrentChapters ||
        previous?.downloadNotifications != next.downloadNotifications) {
      unawaited(connectivity.checkConnectivity().then(apply));
    }
  });

  ref.onDispose(subscription.cancel);
});

/// Pause, resume or cancel a job from its notification action.
Future<void> _handleNotificationAction(Ref ref, String action) async {
  final int split = action.indexOf(':');
  if (split <= 0) return;
  final String verb = action.substring(0, split);
  final String jobId = action.substring(split + 1);
  final DownloadSnapshot snapshot = await ref
      .read(downloadStoreProvider)
      .snapshot();
  DownloadJob? job;
  for (final DownloadJob item in snapshot.jobs) {
    if (item.id == jobId) {
      job = item;
      break;
    }
  }
  if (job == null) return;
  final DownloadManager manager = ref.read(downloadManagerProvider);
  switch (verb) {
    case 'pause':
      await manager.pause(job);
    case 'resume':
      await manager.resume(job);
    case 'cancel':
      await manager.cancel(job);
  }
}
