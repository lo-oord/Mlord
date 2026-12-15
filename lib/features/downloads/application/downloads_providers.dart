import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/app_router.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../data/download_engine.dart';
import '../data/download_manager.dart';
import '../data/download_store.dart';
import '../domain/download_models.dart';

/// Opened once in `main` so every screen can read it synchronously.
final Provider<DownloadStore> downloadStoreProvider = Provider<DownloadStore>(
  (Ref ref) => throw UnimplementedError('DownloadStore is not initialized'),
);

final Provider<DownloadEngine> downloadEngineProvider =
    Provider<DownloadEngine>((Ref ref) {
      final DownloadEngine engine = DownloadEngine(
        ref.watch(downloadStoreProvider),
        headersOf: (String sourceId) =>
            ref.read(sourceByIdProvider(sourceId))?.imageHeaders ??
            const <String, String>{},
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
            ref.watch(sourceByIdProvider(sourceId)) ??
            const EmptyReaderRepository(),
      );
    });

class DownloadSnapshotNotifier extends AsyncNotifier<DownloadSnapshot> {
  @override
  Future<DownloadSnapshot> build() async {
    final DownloadStore store = ref.watch(downloadStoreProvider);
    final StreamSubscription<DownloadSnapshot> subscription = store.stream
        .listen((DownloadSnapshot snapshot) {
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
      return ref.watch(downloadSnapshotProvider).value?.active ??
          const <DownloadJob>[];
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
    chapters: kept.isEmpty ? details.chapters : kept,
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
  running: l10n.downloadsNotifyRunning,
  complete: l10n.downloadsNotifyComplete,
  error: l10n.downloadsNotifyFailed,
);

/// Starts the background engine once and follows connectivity and settings.
final Provider<void> downloadBootstrapProvider = Provider<void>((Ref ref) {
  final DownloadEngine engine = ref.watch(downloadEngineProvider);
  final DownloadManager manager = ref.watch(downloadManagerProvider);
  final AppSettings settings = ref.read(settingsProvider);

  manager.configure(wifiOnly: settings.wifiOnlyImages);
  unawaited(
    engine.start(
      requiresWifi: settings.wifiOnlyImages,
      chaptersAtOnce: settings.downloadConcurrentChapters,
      notifications: settings.downloadNotifications,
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
