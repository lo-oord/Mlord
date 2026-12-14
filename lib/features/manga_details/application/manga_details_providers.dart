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
  return ref
      .watch(mangaDetailsRepositoryProvider)
      .fetchDetails(mangaId)
      .timeout(const Duration(seconds: 15));
});
