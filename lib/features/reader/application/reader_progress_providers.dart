import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/source_ref.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../sync/application/sync_hooks.dart';
import '../../sync/domain/sync_mappers.dart';
import '../../sync/domain/sync_models.dart';
import '../data/shared_prefs_reader_progress_repository.dart';
import '../domain/reader_progress.dart';
import '../domain/reader_progress_repository.dart';
import 'reading_history_providers.dart';

final Provider<ReaderProgressRepository> readerProgressRepositoryProvider =
    Provider<ReaderProgressRepository>(
  (Ref ref) => SharedPrefsReaderProgressRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

/// Last reading place per manga id. Written with a short debounce.
class ReaderProgressNotifier extends Notifier<Map<String, ReaderProgress>> {
  @override
  Map<String, ReaderProgress> build() {
    final Map<String, ReaderProgress> stored = ref
        .watch(readerProgressRepositoryProvider)
        .read();
    // Old installs keyed progress by the local id; that work belongs to the
    // first source, so nothing is lost after the switch to composite keys.
    return <String, ReaderProgress>{
      for (final MapEntry<String, ReaderProgress> entry in stored.entries)
        (entry.key.contains('|') ? entry.key : 'teamx|${entry.key}'): entry.value,
    };
  }

  void save(String mangaId, ReaderProgress progress) {
    final ReaderProgress? current = state[mangaId];
    if (current != null &&
        current.chapter == progress.chapter &&
        current.page == progress.page &&
        (current.progress - progress.progress).abs() < 0.005) {
      return;
    }
    final Map<String, ReaderProgress> next = <String, ReaderProgress>{
      ...state,
      mangaId: progress,
    };
    ref.read(readerProgressRepositoryProvider).write(next);
    state = next;
    SyncHooks.instance.localChange(SyncTable.readingProgress, mangaId);
    if (current == null || current.chapter != progress.chapter) {
      final MangaRef work = MangaRef.fromKey(mangaId);
      ref.read(readingHistoryProvider.notifier).record(
            sourceId: work.sourceId,
            mangaId: work.mangaId,
            chapterId: chapterIdFromNumber(progress.chapter),
            chapterNumber: progress.chapter,
            readAt: progress.updatedAt,
          );
    }
  }

  /// Applies one pulled row (already merged) without queueing it again.
  void applySyncedProgress(String key, ReaderProgress? progress) {
    final Map<String, ReaderProgress> next = <String, ReaderProgress>{...state};
    if (progress == null) {
      next.remove(key);
    } else {
      next[key] = progress;
    }
    ref.read(readerProgressRepositoryProvider).write(next);
    state = next;
  }

  void applySyncedAll(Map<String, ReaderProgress> progress) {
    ref.read(readerProgressRepositoryProvider).write(progress);
    state = progress;
  }
}

final NotifierProvider<ReaderProgressNotifier, Map<String, ReaderProgress>>
    readerProgressProvider =
    NotifierProvider<ReaderProgressNotifier, Map<String, ReaderProgress>>(
  ReaderProgressNotifier.new,
);
