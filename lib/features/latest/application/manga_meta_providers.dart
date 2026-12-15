import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/source_ref.dart';
import '../../../core/storage/preferences_provider.dart';
import '../data/manga_meta_store.dart';
import '../domain/manga_meta.dart';
import 'latest_providers.dart';

final Provider<MangaMetaStore> mangaMetaStoreProvider =
    Provider<MangaMetaStore>(
      (Ref ref) => MangaMetaStore(ref.watch(sharedPreferencesProvider)),
    );

final Provider<MetaRequestQueue> metaRequestQueueProvider =
    Provider<MetaRequestQueue>((Ref ref) => MetaRequestQueue());

/// Facts of one work, read from the twelve hour cache or fetched once.
/// The family key is `sourceId|mangaId`, so the cache is per source.
final mangaMetaProvider = FutureProvider.family<MangaMeta?, String>((
  Ref ref,
  String key,
) async {
  final MangaRef target = MangaRef.fromKey(key);
  final MangaMetaStore store = ref.watch(mangaMetaStoreProvider);
  final MangaMeta? cached = store.read(key);
  if (cached != null) return cached;
  final MetaRequestQueue queue = ref.watch(metaRequestQueueProvider);
  final MangaMeta? meta = await queue.run<MangaMeta?>(
    () => ref
        .read(mangaRepositoryProvider)
        .fetchMeta(target.mangaId),
  );
  if (meta != null) store.write(key, meta);
  return meta;
});
