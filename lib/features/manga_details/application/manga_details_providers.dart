import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_manga_details_repository.dart';
import '../domain/manga_details.dart';
import '../domain/manga_details_repository.dart';

final Provider<MangaDetailsRepository> mangaDetailsRepositoryProvider =
    Provider<MangaDetailsRepository>(
  (Ref ref) => const MockMangaDetailsRepository(),
);

final mangaDetailsProvider = FutureProvider.family<MangaDetails, String>((
  Ref ref,
  String mangaId,
) {
  return ref.watch(mangaDetailsRepositoryProvider).fetchDetails(mangaId);
});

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
