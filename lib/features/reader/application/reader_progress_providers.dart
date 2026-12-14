import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/shared_prefs_reader_progress_repository.dart';
import '../domain/reader_progress.dart';
import '../domain/reader_progress_repository.dart';

final Provider<ReaderProgressRepository> readerProgressRepositoryProvider =
    Provider<ReaderProgressRepository>(
  (Ref ref) => SharedPrefsReaderProgressRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

/// Last reading place per manga id. Written with a short debounce.
class ReaderProgressNotifier extends Notifier<Map<String, ReaderProgress>> {
  @override
  Map<String, ReaderProgress> build() =>
      ref.watch(readerProgressRepositoryProvider).read();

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
  }
}

final NotifierProvider<ReaderProgressNotifier, Map<String, ReaderProgress>>
    readerProgressProvider =
    NotifierProvider<ReaderProgressNotifier, Map<String, ReaderProgress>>(
  ReaderProgressNotifier.new,
);
