import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../sync/application/sync_hooks.dart';
import '../../sync/domain/client_id.dart';
import '../../sync/domain/sync_models.dart';
import '../data/shared_prefs_reading_history_repository.dart';
import '../domain/reading_history_item.dart';

final Provider<SharedPrefsReadingHistoryRepository>
    readingHistoryRepositoryProvider =
    Provider<SharedPrefsReadingHistoryRepository>(
  (Ref ref) => SharedPrefsReadingHistoryRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

class ReadingHistoryNotifier extends Notifier<List<ReadingHistoryItem>> {
  @override
  List<ReadingHistoryItem> build() =>
      ref.watch(readingHistoryRepositoryProvider).read();

  /// Adds one opened chapter and keeps the newest 200 rows.
  void record({
    required String sourceId,
    required String mangaId,
    required String chapterId,
    required double? chapterNumber,
    required DateTime readAt,
  }) {
    final ReadingHistoryItem item = ReadingHistoryItem(
      id: newClientId(),
      sourceId: sourceId,
      mangaId: mangaId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      readAt: readAt.toUtc(),
      clientUpdatedAt: DateTime.now().toUtc(),
    );
    final List<ReadingHistoryItem> next = <ReadingHistoryItem>[
      item,
      ...state,
    ]..sort(
        (ReadingHistoryItem a, ReadingHistoryItem b) =>
            b.readAt.compareTo(a.readAt),
      );
    final List<ReadingHistoryItem> trimmed =
        next.length > SharedPrefsReadingHistoryRepository.maxEntries
            ? next.sublist(0, SharedPrefsReadingHistoryRepository.maxEntries)
            : next;
    _save(trimmed);
    SyncHooks.instance.localChange(SyncTable.readingHistory, item.id);
  }

  void applySyncedAll(List<ReadingHistoryItem> items) {
    _save(items);
  }

  void _save(List<ReadingHistoryItem> items) {
    ref.read(readingHistoryRepositoryProvider).write(items);
    state = items;
  }
}

final NotifierProvider<ReadingHistoryNotifier, List<ReadingHistoryItem>>
    readingHistoryProvider =
    NotifierProvider<ReadingHistoryNotifier, List<ReadingHistoryItem>>(
      ReadingHistoryNotifier.new,
    );
