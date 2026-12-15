import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/manga.dart';
import '../../../core/domain/source_ref.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../latest/application/latest_providers.dart';
import '../data/shared_prefs_library_repository.dart';
import '../domain/library_entry.dart';
import '../domain/library_repository.dart';
import '../../manga_details/application/manga_details_providers.dart';
import '../../manga_details/domain/manga_details.dart';
import '../domain/library_section.dart';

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
    _save(<String, LibraryEntry>{
      ...state,
      key: LibraryEntry(
        mangaId: mangaId,
        sourceId: sourceId,
        title: snapshot?.title ?? '',
        coverUrl: snapshot?.coverUrl ?? '',
        latestChapter: snapshot?.latestChapter ?? 0,
        rating: snapshot?.rating ?? 0,
        section: section,
        addedAt: DateTime.now(),
      ),
    });
  }

  void remove(String key) {
    final Map<String, LibraryEntry> next = <String, LibraryEntry>{...state}
      ..remove(key);
    _save(next);
  }

  void moveTo(String key, LibrarySection section) {
    final LibraryEntry? entry = state[key];
    if (entry == null || entry.section == section) return;
    _save(<String, LibraryEntry>{
      ...state,
      key: entry.copyWith(section: section),
    });
  }

  /// Fills the snapshot of an old entry once its source answers.
  void updateSnapshot(String key, MangaDetails details) {
    final LibraryEntry? entry = state[key];
    if (entry == null || entry.title.isNotEmpty) return;
    _save(<String, LibraryEntry>{
      ...state,
      key: LibraryEntry(
        mangaId: entry.mangaId,
        sourceId: entry.sourceId,
        title: details.title,
        coverUrl: details.coverUrl,
        latestChapter: details.chapters.isEmpty
            ? entry.latestChapter
            : details.chapters.last.number,
        rating: details.rating,
        section: entry.section,
        addedAt: entry.addedAt,
      ),
    });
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

/// Old entries saved before this version have no snapshot. Their own source,
/// active or not, fills it once, so the library shows every work.
final FutureProvider<void> libraryHydrationProvider = FutureProvider<void>((
  Ref ref,
) async {
  final List<LibraryEntry> missing = ref
      .watch(libraryProvider)
      .values
      .where((LibraryEntry entry) => entry.title.isEmpty)
      .toList(growable: false);
  for (final LibraryEntry entry in missing) {
    try {
      final MangaDetails details = await ref
          .read(detailsRepositoryProvider(entry.key))
          .fetchDetails(entry.mangaId);
      ref.read(libraryProvider.notifier).updateSnapshot(entry.key, details);
    } on Object {
      // A removed source keeps the entry as it is.
    }
  }
});

/// Library content grouped by section, newest addition first.
final Provider<Map<LibrarySection, List<Manga>>> librarySectionsProvider =
    Provider<Map<LibrarySection, List<Manga>>>((Ref ref) {
  final Map<String, LibraryEntry> entries = ref.watch(libraryProvider);
  final List<Manga> catalogue =
      ref.watch(latestMangaProvider).value?.items ?? const <Manga>[];
  final Map<String, Manga> byId = <String, Manga>{
    for (final Manga manga in catalogue) manga.id: manga,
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
            genres: const <String>[],
            latestChapter: entry.latestChapter,
            updatedAt: null,
            isNew: false,
            description: '',
            releaseYear: null,
            rating: entry.rating,
            status: null,
          );
    final Manga? manga =
        snapshot ?? byId[entry.mangaId];
    if (manga != null) sections[entry.section]!.add(manga);
  }
  return sections;
});
