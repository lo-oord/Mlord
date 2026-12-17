import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/shared_prefs_reading_time_repository.dart';
import '../domain/reading_time_repository.dart';
import 'reading_stats_providers.dart';

final Provider<ReadingTimeRepository> readingTimeRepositoryProvider =
    Provider<ReadingTimeRepository>(
  (Ref ref) => SharedPrefsReadingTimeRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

/// Reading seconds of all sessions, saved after every minute of reading.
class ReadingTimeNotifier extends Notifier<int> {
  late final ReadingTimeRepository _repository =
      ref.watch(readingTimeRepositoryProvider);

  @override
  int build() => _repository.readSeconds();

  void add(int seconds) {
    if (seconds <= 0) return;
    _repository.writeSeconds(state + seconds);
    state = state + seconds;
    ref.read(readingStatsProvider.notifier).addSeconds(DateTime.now(), seconds);
  }
}

final NotifierProvider<ReadingTimeNotifier, int> readingTimeProvider =
    NotifierProvider<ReadingTimeNotifier, int>(ReadingTimeNotifier.new);
