import 'package:flutter_riverpod/flutter_riverpod.dart';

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
final mangaMetaProvider = FutureProvider.family<MangaMeta?, String>((
  Ref ref,
  String mangaId,
) async {
  final MangaMetaStore store = ref.watch(mangaMetaStoreProvider);
  final MangaMeta? cached = store.read(mangaId);
  if (cached != null) return cached;
  final MetaRequestQueue queue = ref.watch(metaRequestQueueProvider);
  final MangaMeta? meta = await queue.run<MangaMeta?>(
    () => ref.read(mangaRepositoryProvider).fetchMeta(mangaId),
  );
  if (meta != null) store.write(meta);
  return meta;
});
