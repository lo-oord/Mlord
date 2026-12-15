import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/source_ref.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../data/manga_details_cache.dart';
import '../domain/manga_details.dart';
import '../domain/manga_details_repository.dart';

/// Details always come from the source that owns the work, not the active
/// one. A disabled source still serves reading and updates.
final detailsRepositoryProvider =
    Provider.family<MangaDetailsRepository, String>((Ref ref, String key) {
      final MangaRef target = MangaRef.fromKey(key);
      return ref.watch(sourceByIdProvider(target.sourceId)) ??
          const EmptyDetailsRepository();
    });

final Provider<MangaDetailsCache> mangaDetailsCacheProvider =
    Provider<MangaDetailsCache>(
      (Ref ref) => MangaDetailsCache(ref.watch(sharedPreferencesProvider)),
    );

/// Key is `sourceId|mangaId`, so two sources never share a cache row.
final mangaDetailsProvider = FutureProvider.family<MangaDetails, String>((
  Ref ref,
  String key,
) async {
  final MangaDetailsCache cache = ref.watch(mangaDetailsCacheProvider);
  final MangaDetailsRepository repository = ref.watch(
    detailsRepositoryProvider(key),
  );
  final String mangaId = MangaRef.fromKey(key).mangaId;
  final MangaDetails? cached = cache.read(key);
  if (cached != null) {
    // Show the saved copy at once, then refresh it quietly in the background.
    unawaited(
      repository
          .fetchDetails(mangaId)
          .then((MangaDetails fresh) => cache.write(key, fresh))
          .catchError((Object _) {}),
    );
    return cached;
  }
  final MangaDetails details = await repository.fetchDetails(mangaId);
  await cache.write(key, details);
  return details;
});
