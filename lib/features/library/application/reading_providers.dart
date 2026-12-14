import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Chapters the user opened in this session, per manga id.
class ReadChaptersNotifier extends Notifier<Map<String, Set<int>>> {
  @override
  Map<String, Set<int>> build() => const <String, Set<int>>{};

  void markRead(String mangaId, int chapterNumber) {
    final Set<int> current = state[mangaId] ?? const <int>{};
    state = <String, Set<int>>{
      ...state,
      mangaId: <int>{...current, chapterNumber},
    };
  }

  void clear(String mangaId) {
    final Map<String, Set<int>> next = <String, Set<int>>{...state}
      ..remove(mangaId);
    state = next;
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
