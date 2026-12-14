import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'library_providers.dart';

/// Chapters the user opened, per manga id. Saved after every change.
class ReadChaptersNotifier extends Notifier<Map<String, Set<int>>> {
  @override
  Map<String, Set<int>> build() =>
      ref.watch(libraryRepositoryProvider).readProgress();

  void markRead(String mangaId, int chapterNumber) {
    final Set<int> current = state[mangaId] ?? const <int>{};
    _save(<String, Set<int>>{
      ...state,
      mangaId: <int>{...current, chapterNumber},
    });
  }

  void markReadMany(String mangaId, Iterable<int> chapterNumbers) {
    final Set<int> current = state[mangaId] ?? const <int>{};
    _save(<String, Set<int>>{
      ...state,
      mangaId: <int>{...current, ...chapterNumbers},
    });
  }

  void markUnreadMany(String mangaId, Iterable<int> chapterNumbers) {
    final Set<int> current = state[mangaId] ?? const <int>{};
    final Set<int> next = <int>{...current}..removeAll(chapterNumbers);
    final Map<String, Set<int>> progress = <String, Set<int>>{...state};
    if (next.isEmpty) {
      progress.remove(mangaId);
    } else {
      progress[mangaId] = next;
    }
    _save(progress);
  }

  void setReadSet(String mangaId, Set<int> chapters) {
    final Map<String, Set<int>> progress = <String, Set<int>>{...state};
    if (chapters.isEmpty) {
      progress.remove(mangaId);
    } else {
      progress[mangaId] = <int>{...chapters};
    }
    _save(progress);
  }

  void clear(String mangaId) {
    final Map<String, Set<int>> next = <String, Set<int>>{...state}
      ..remove(mangaId);
    _save(next);
  }

  void _save(Map<String, Set<int>> progress) {
    ref.read(libraryRepositoryProvider).writeProgress(progress);
    state = progress;
  }
}

final NotifierProvider<ReadChaptersNotifier, Map<String, Set<int>>>
    readChaptersProvider =
    NotifierProvider<ReadChaptersNotifier, Map<String, Set<int>>>(
  ReadChaptersNotifier.new,
);

final readChaptersForProvider =
    Provider.family<Set<int>, String>((Ref ref, String mangaId) {
  return ref.watch(readChaptersProvider)[mangaId] ?? const <int>{};
});

/// Highest chapter the user reached, or null when nothing was read.
final lastReadChapterProvider =
    Provider.family<int?, String>((Ref ref, String mangaId) {
  final Set<int> read = ref.watch(readChaptersForProvider(mangaId));
  if (read.isEmpty) return null;
  return read.reduce((int a, int b) => a > b ? a : b);
});
