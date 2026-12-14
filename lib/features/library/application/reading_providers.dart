import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'library_providers.dart';

/// Chapters the user opened, per manga id. Saved after every change.
class ReadChaptersNotifier extends Notifier<Map<String, Set<double>>> {
  @override
  Map<String, Set<double>> build() =>
      ref.watch(libraryRepositoryProvider).readProgress();

  void markRead(String mangaId, double chapterNumber) {
    final Set<double> current = state[mangaId] ?? const <double>{};
    _save(<String, Set<double>>{
      ...state,
      mangaId: <double>{...current, chapterNumber},
    });
  }

  /// Replaces the read chapters of one manga. Used by multi-select actions.
  void setChapters(String mangaId, Set<double> chapters) {
    final Map<String, Set<double>> next = <String, Set<double>>{...state};
    if (chapters.isEmpty) {
      next.remove(mangaId);
    } else {
      next[mangaId] = <double>{...chapters};
    }
    _save(next);
  }

  void clear(String mangaId) {
    final Map<String, Set<double>> next = <String, Set<double>>{...state}
      ..remove(mangaId);
    _save(next);
  }

  void _save(Map<String, Set<double>> progress) {
    ref.read(libraryRepositoryProvider).writeProgress(progress);
    state = progress;
  }
}

final NotifierProvider<ReadChaptersNotifier, Map<String, Set<double>>>
readChaptersProvider =
    NotifierProvider<ReadChaptersNotifier, Map<String, Set<double>>>(
      ReadChaptersNotifier.new,
    );

final readChaptersForProvider = Provider.family<Set<double>, String>((
  Ref ref,
  String mangaId,
) {
  return ref.watch(readChaptersProvider)[mangaId] ?? const <double>{};
});

/// Highest chapter the user reached, or null when nothing was read.
final lastReadChapterProvider = Provider.family<double?, String>((
  Ref ref,
  String mangaId,
) {
  final Set<double> read = ref.watch(readChaptersForProvider(mangaId));
  if (read.isEmpty) return null;
  return read.reduce((double a, double b) => a > b ? a : b);
});
