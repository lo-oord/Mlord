import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../sync/application/sync_hooks.dart';
import '../../sync/domain/sync_models.dart';
import '../data/shared_prefs_reading_stats_repository.dart';
import '../domain/reading_stats.dart';

final Provider<SharedPrefsReadingStatsRepository> readingStatsRepositoryProvider =
    Provider<SharedPrefsReadingStatsRepository>(
  (Ref ref) => SharedPrefsReadingStatsRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

class ReadingStatsNotifier extends Notifier<Map<String, DailyReadingStats>> {
  @override
  Map<String, DailyReadingStats> build() =>
      ref.watch(readingStatsRepositoryProvider).read();

  void addSeconds(DateTime now, int seconds) {
    if (seconds <= 0) return;
    final String day = dayKey(now.toLocal());
    final DailyReadingStats current = state[day] ??
        DailyReadingStats(
          secondsRead: 0,
          chaptersRead: 0,
          clientUpdatedAt: DateTime.now().toUtc(),
        );
    _save(<String, DailyReadingStats>{
      ...state,
      day: current.copyWith(
        secondsRead: current.secondsRead + seconds,
        clientUpdatedAt: DateTime.now().toUtc(),
      ),
    });
    SyncHooks.instance.localChange(SyncTable.readingStatsDaily, day);
  }

  void addChapters(DateTime now, int chapters) {
    if (chapters <= 0) return;
    final String day = dayKey(now.toLocal());
    final DailyReadingStats current = state[day] ??
        DailyReadingStats(
          secondsRead: 0,
          chaptersRead: 0,
          clientUpdatedAt: DateTime.now().toUtc(),
        );
    _save(<String, DailyReadingStats>{
      ...state,
      day: current.copyWith(
        chaptersRead: current.chaptersRead + chapters,
        clientUpdatedAt: DateTime.now().toUtc(),
      ),
    });
    SyncHooks.instance.localChange(SyncTable.readingStatsDaily, day);
  }

  /// Applies merged cloud totals (highest value per day) without queueing.
  void applySynced(Map<String, DailyReadingStats> incoming) {
    if (incoming.isEmpty) return;
    final Map<String, DailyReadingStats> next =
        <String, DailyReadingStats>{...state};
    bool changed = false;
    for (final MapEntry<String, DailyReadingStats> entry in incoming.entries) {
      final DailyReadingStats? current = next[entry.key];
      if (current == null) {
        next[entry.key] = entry.value;
        changed = true;
        continue;
      }
      final int seconds = current.secondsRead > entry.value.secondsRead
          ? current.secondsRead
          : entry.value.secondsRead;
      final int chapters = current.chaptersRead > entry.value.chaptersRead
          ? current.chaptersRead
          : entry.value.chaptersRead;
      final DateTime stamp = current.clientUpdatedAt.isAfter(
        entry.value.clientUpdatedAt,
      )
          ? current.clientUpdatedAt
          : entry.value.clientUpdatedAt;
      if (seconds != current.secondsRead ||
          chapters != current.chaptersRead ||
          stamp != current.clientUpdatedAt) {
        next[entry.key] = DailyReadingStats(
          secondsRead: seconds,
          chaptersRead: chapters,
          clientUpdatedAt: stamp,
        );
        changed = true;
      }
    }
    if (changed) _save(next);
  }

  void replaceAllSynced(Map<String, DailyReadingStats> stats) {
    _save(stats);
  }

  void _save(Map<String, DailyReadingStats> stats) {
    ref.read(readingStatsRepositoryProvider).write(stats);
    state = stats;
  }
}

final NotifierProvider<ReadingStatsNotifier, Map<String, DailyReadingStats>>
    readingStatsProvider =
    NotifierProvider<ReadingStatsNotifier, Map<String, DailyReadingStats>>(
      ReadingStatsNotifier.new,
    );
