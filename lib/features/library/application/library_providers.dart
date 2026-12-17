import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/manga.dart';
import '../../../core/domain/source_ref.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../latest/application/latest_providers.dart';
import '../../latest/application/manga_meta_providers.dart';
import '../../latest/data/manga_meta_store.dart';
import '../../latest/domain/manga_meta.dart';
import '../../sources/application/sources_providers.dart';
import '../../sync/application/sync_hooks.dart';
import '../../sync/domain/sync_models.dart';
import '../data/shared_prefs_library_repository.dart';
import '../domain/library_entry.dart';
import '../domain/library_repository.dart';
import '../domain/library_section.dart';

/// Keys of every work saved in the library. Cards watch only their own key.
final Provider<Set<String>> libraryKeysProvider = Provider<Set<String>>(
  (Ref ref) => ref.watch(
    libraryProvider.select(
      (Map<String, LibraryEntry> entries) => entries.keys.toSet(),
    ),
  ),
);

final Provider<LibraryRepository> libraryRepositoryProvider =
    Provider<LibraryRepository>((Ref ref) => SharedPrefsLibraryRepository(
          ref.watch(sharedPreferencesProvider),
        ));

class LibraryNotifier extends Notifier<Map<String, LibraryEntry>> {
  @override
  Map<String, LibraryEntry> build() {
    final Map<String, LibraryEntry> stored = ref
        .watch(libraryRepositoryProvider)
        .read();
    // Old installs saved the local id only: they belong to the first source.
    final Map<String, LibraryEntry> migrated = <String, LibraryEntry>{};
    for (final MapEntry<String, LibraryEntry> item in stored.entries) {
      final LibraryEntry entry = item.value;
      final LibraryEntry fixed = entry.sourceId.isEmpty
          ? LibraryEntry(
              mangaId: entry.mangaId,
              sourceId: LibraryEntryDefaults.sourceId,
              title: entry.title,
              coverUrl: entry.coverUrl,
              latestChapter: entry.latestChapter,
              rating: entry.rating,
              genres: entry.genres,
              status: entry.status,
              releaseYear: entry.releaseYear,
              chapterCount: entry.chapterCount,
              section: entry.section,
              addedAt: entry.addedAt,
            )
          : entry;
      migrated[fixed.key] = fixed;
    }
    return migrated;
  }

  LibraryEntry? entryOf(String key) => state[key];

  bool contains(String key) => state.containsKey(key);

  void addTo(
    String mangaId,
    LibrarySection section, {
    String sourceId = '',
    Manga? snapshot,
  }) {
    final String key = mangaKey(sourceId, mangaId);
    // The card already fetched the facts of this work, so the saved copy is
    // complete at once and the library tile needs no network.
    final MangaMeta? meta = ref.read(mangaMetaStoreProvider).read(key);
    final LibraryEntry added = LibraryEntry(
        mangaId: mangaId,
        sourceId: sourceId,
        title: snapshot?.title ?? meta?.title ?? '',
        coverUrl: snapshot?.coverUrl ?? meta?.coverUrl ?? '',
        latestChapter: (snapshot?.latestChapter ?? 0) > 0
            ? snapshot!.latestChapter
            : meta?.latestChapter ?? 0,
        rating: (snapshot?.rating ?? 0) > 0
            ? snapshot!.rating
            : meta?.rating ?? 0,
        genres: snapshot?.genres.isNotEmpty ?? false
            ? snapshot!.genres
            : meta?.genres ?? const <String>[],
        status: snapshot?.status ?? meta?.status,
        releaseYear: snapshot?.releaseYear ?? meta?.releaseYear,
        chapterCount: (snapshot?.chapterCount ?? 0) > 0
            ? snapshot!.chapterCount
            : meta?.chapterCount ?? 0,
        section: section,
        addedAt: DateTime.now(),
    );
    _save(<String, LibraryEntry>{...state, key: added});
    SyncHooks.instance.localChange(SyncTable.libraryEntries, key);
  }

  void remove(String key) {
    final LibraryEntry? removed = state[key];
    if (removed == null) return;
    final Map<String, LibraryEntry> next = <String, LibraryEntry>{...state}
      ..remove(key);
    _save(next);
    SyncHooks.instance.localChange(
      SyncTable.libraryEntries,
      key,
      removedEntry: removed,
    );
  }

  void moveTo(String key, LibrarySection section) {
    final LibraryEntry? entry = state[key];
    if (entry == null || entry.section == section) return;
    _save(<String, LibraryEntry>{
      ...state,
      key: entry.copyWith(section: section),
    });
    SyncHooks.instance.localChange(SyncTable.libraryEntries, key);
  }

  /// Fills what an old entry misses once, so the next read is offline.
  void applyMeta(String key, MangaMeta meta) {
    final LibraryEntry? entry = state[key];
    if (entry == null) return;
    final bool complete =
        entry.title.isNotEmpty &&
        entry.genres.isNotEmpty &&
        entry.status != null &&
        entry.releaseYear != null &&
        entry.chapterCount > 0;
    if (complete) return;
    final LibraryEntry filled = LibraryEntry(
      mangaId: entry.mangaId,
      sourceId: entry.sourceId,
      title: entry.title.isEmpty ? meta.title ?? '' : entry.title,
      coverUrl: entry.coverUrl.isEmpty ? meta.coverUrl ?? '' : entry.coverUrl,
      latestChapter: entry.latestChapter > 0
          ? entry.latestChapter
          : meta.latestChapter ?? 0,
      rating: entry.rating > 0 ? entry.rating : meta.rating,
      genres: entry.genres.isEmpty ? meta.genres : entry.genres,
      status: entry.status ?? meta.status,
      releaseYear: entry.releaseYear ?? meta.releaseYear,
      chapterCount: entry.chapterCount > 0
          ? entry.chapterCount
          : meta.chapterCount ?? 0,
      section: entry.section,
      addedAt: entry.addedAt,
    );
    // A source without a total chapter count leaves the entry unclear; write
    // only a real improvement so the lazy fill cannot run in a circle.
    if (_sameSnapshot(entry, filled)) return;
    _save(<String, LibraryEntry>{...state, key: filled});
    SyncHooks.instance.localChange(SyncTable.libraryEntries, key);
  }

  /// Replaces the library from a pulled cloud set without queueing new rows.
  void applySyncedAll(Map<String, LibraryEntry> entries) {
    ref.read(libraryRepositoryProvider).write(entries);
    state = entries;
  }

  bool _sameSnapshot(LibraryEntry a, LibraryEntry b) {
    if (a.title != b.title ||
        a.coverUrl != b.coverUrl ||
        a.latestChapter != b.latestChapter ||
        a.rating != b.rating ||
        a.status != b.status ||
        a.releaseYear != b.releaseYear ||
        a.chapterCount != b.chapterCount) {
      return false;
    }
    if (a.genres.length != b.genres.length) return false;
    for (int i = 0; i < a.genres.length; i++) {
      if (a.genres[i] != b.genres[i]) return false;
    }
    return true;
  }

  void _save(Map<String, LibraryEntry> entries) {
    ref.read(libraryRepositoryProvider).write(entries);
    state = entries;
  }
}

final NotifierProvider<LibraryNotifier, Map<String, LibraryEntry>>
    libraryProvider =
    NotifierProvider<LibraryNotifier, Map<String, LibraryEntry>>(
  LibraryNotifier.new,
);

abstract final class LibraryEntryDefaults {
  static const String sourceId = 'teamx';
}

final libraryEntryProvider = Provider.family<LibraryEntry?, String>((
  Ref ref,
  String key,
) {
  return ref.watch(libraryProvider)[key];
});

/// Keys that a running hydration already claimed.
final Provider<Set<String>> hydratingKeysProvider = Provider<Set<String>>(
  (Ref ref) => <String>{},
);

/// Old entries miss some fields. Their own source, active or not, fills them
/// once, three requests at a time, and the result is saved for next time.
final FutureProvider<void> libraryHydrationProvider = FutureProvider<void>((
  Ref ref,
) async {
  final List<LibraryEntry> missing = ref
      .watch(libraryProvider)
      .values
      .where((LibraryEntry entry) => entry.needsSnapshot)
      .toList(growable: false);
  final Set<String> claimed = ref.watch(hydratingKeysProvider);
  final List<LibraryEntry> pending = missing
      .where((LibraryEntry entry) => !claimed.contains(entry.key))
      .toList(growable: false);
  if (pending.isEmpty) return;
  final MangaMetaStore store = ref.watch(mangaMetaStoreProvider);
  final MetaRequestQueue queue = ref.watch(metaRequestQueueProvider);
  await Future.wait(<Future<void>>[
    for (final LibraryEntry entry in pending)
      queue.run<void>(() async {
        if (!claimed.add(entry.key)) return;
        try {
          MangaMeta? meta = store.read(entry.key);
          if (meta == null) {
            final source = ref.read(sourceByIdProvider(entry.sourceId));
            if (source == null) return;
            meta = await source.fetchMeta(entry.mangaId);
            if (meta != null) store.write(entry.key, meta);
          }
          if (meta != null) {
            ref.read(libraryProvider.notifier).applyMeta(entry.key, meta);
          }
        } on Object {
          // A removed or offline source keeps the entry as it is.
        } finally {
          claimed.remove(entry.key);
        }
      }),
  ]);
});

/// Library content grouped by section, newest addition first.
final Provider<Map<LibrarySection, List<Manga>>> librarySectionsProvider =
    Provider<Map<LibrarySection, List<Manga>>>((Ref ref) {
  final Map<String, LibraryEntry> entries = ref.watch(libraryProvider);
  final AsyncValue<LatestState> latest = ref.watch(latestMangaProvider);
  // A loading refresh or source switch must not fill cards from the old list.
  final List<Manga> catalogue = latest.isLoading || !latest.hasValue
      ? const <Manga>[]
      : latest.value!.items;
  final Map<String, Manga> byId = <String, Manga>{
    for (final Manga manga in catalogue)
      mangaKey(manga.sourceId, manga.id): manga,
  };

  final Map<LibrarySection, List<Manga>> sections =
      <LibrarySection, List<Manga>>{
    for (final LibrarySection section in LibrarySection.values)
      section: <Manga>[],
  };

  final List<LibraryEntry> sorted = entries.values.toList()
    ..sort((LibraryEntry a, LibraryEntry b) => b.addedAt.compareTo(a.addedAt));

  for (final LibraryEntry entry in sorted) {
    final Manga? snapshot = entry.title.isEmpty
        ? null
        : Manga(
            id: entry.mangaId,
            sourceId: entry.sourceId,
            title: entry.title,
            coverUrl: entry.coverUrl,
            genres: entry.genres,
            latestChapter: entry.latestChapter,
            updatedAt: null,
            isNew: false,
            description: '',
            releaseYear: entry.releaseYear,
            rating: entry.rating,
            status: entry.status,
            chapterCount: entry.chapterCount,
          );
    final Manga? manga = snapshot ?? byId[entry.key];
    if (manga != null) sections[entry.section]!.add(manga);
  }
  return sections;
});
