import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../data/manga_details_cache.dart';
import '../domain/manga_details.dart';
import '../domain/manga_details_repository.dart';

final Provider<MangaDetailsRepository> mangaDetailsRepositoryProvider =
    Provider<MangaDetailsRepository>((Ref ref) {
      if (ref.watch(activeSourceProvider) == null) {
        return const EmptyDetailsRepository();
      }
      return ref.watch(teamXRepositoryProvider);
    });

final Provider<MangaDetailsCache> mangaDetailsCacheProvider =
    Provider<MangaDetailsCache>(
      (Ref ref) => MangaDetailsCache(ref.watch(sharedPreferencesProvider)),
    );

final mangaDetailsProvider = FutureProvider.family<MangaDetails, String>((
  Ref ref,
  String mangaId,
) async {
  final MangaDetailsCache cache = ref.watch(mangaDetailsCacheProvider);
  final MangaDetails? cached = cache.read(mangaId);
  if (cached != null) return cached;
  final MangaDetails details = await ref
      .watch(mangaDetailsRepositoryProvider)
      .fetchDetails(mangaId);
  await cache.write(details);
  return details;
});
