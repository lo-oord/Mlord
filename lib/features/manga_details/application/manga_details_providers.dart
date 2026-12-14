import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../domain/manga_details.dart';
import '../domain/manga_details_repository.dart';

final Provider<MangaDetailsRepository> mangaDetailsRepositoryProvider =
    Provider<MangaDetailsRepository>((Ref ref) {
      if (ref.watch(activeSourceProvider) == null) {
        return const EmptyDetailsRepository();
      }
      return ref.watch(teamXRepositoryProvider);
    });

final mangaDetailsProvider = FutureProvider.family<MangaDetails, String>((
  Ref ref,
  String mangaId,
) {
  return ref.watch(mangaDetailsRepositoryProvider).fetchDetails(mangaId);
});
