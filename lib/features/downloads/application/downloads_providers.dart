import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/shared_prefs_download_repository.dart';
import '../domain/download_repository.dart';
import '../domain/download_storage_service.dart';
import '../domain/download_task.dart';

final Provider<DownloadRepository> downloadRepositoryProvider =
    Provider<DownloadRepository>(
  (Ref ref) => SharedPrefsDownloadRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

final Provider<DownloadStorageService> downloadStorageServiceProvider =
    Provider<DownloadStorageService>(
  (Ref ref) => const DeviceDownloadStorageService(),
);

final FutureProvider<int> downloadsUsedBytesProvider =
    FutureProvider<int>((Ref ref) {
  return ref.watch(downloadStorageServiceProvider).downloadsBytes();
});

final FutureProvider<int> freeDiskBytesProvider = FutureProvider<int>((Ref ref) {
  return ref.watch(downloadStorageServiceProvider).freeBytes();
});

class DownloadsNotifier extends Notifier<List<DownloadTask>> {
  @override
  List<DownloadTask> build() =>
      ref.watch(downloadRepositoryProvider).read();

  void pause(String id) => _updateStatus(id, DownloadStatus.paused);

  void resume(String id) => _updateStatus(id, DownloadStatus.pending);

  void cancel(String id) {
    _save(<DownloadTask>[
      for (final DownloadTask task in state)
        if (task.id != id) task,
    ]);
  }

  void clearCompleted() {
    _save(<DownloadTask>[
      for (final DownloadTask task in state)
        if (!task.isCompleted) task,
    ]);
  }

  void _updateStatus(String id, DownloadStatus status) {
    _save(<DownloadTask>[
      for (final DownloadTask task in state)
        task.id == id ? task.copyWith(status: status) : task,
    ]);
  }

  void _save(List<DownloadTask> tasks) {
    ref.read(downloadRepositoryProvider).write(tasks);
    state = tasks;
  }
}

final NotifierProvider<DownloadsNotifier, List<DownloadTask>>
    downloadsProvider =
    NotifierProvider<DownloadsNotifier, List<DownloadTask>>(
  DownloadsNotifier.new,
);

final Provider<List<DownloadTask>> activeDownloadsProvider =
    Provider<List<DownloadTask>>((Ref ref) {
  return ref
      .watch(downloadsProvider)
      .where((DownloadTask task) => !task.isCompleted)
      .toList(growable: false);
});

final Provider<List<DownloadTask>> completedDownloadsProvider =
    Provider<List<DownloadTask>>((Ref ref) {
  return ref
      .watch(downloadsProvider)
      .where((DownloadTask task) => task.isCompleted)
      .toList(growable: false);
});
