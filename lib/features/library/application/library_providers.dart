import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/manga.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../latest/application/latest_providers.dart';
import '../data/shared_prefs_library_repository.dart';
import '../domain/library_entry.dart';
import '../domain/library_repository.dart';
import '../domain/library_section.dart';

final Provider<LibraryRepository> libraryRepositoryProvider =
    Provider<LibraryRepository>((Ref ref) => SharedPrefsLibraryRepository(
          ref.watch(sharedPreferencesProvider),
        ));

class LibraryNotifier extends Notifier<Map<String, LibraryEntry>> {
  @override
  Map<String, LibraryEntry> build() =>
      ref.watch(libraryRepositoryProvider).read();

  LibraryEntry? entryOf(String mangaId) => state[mangaId];

  bool contains(String mangaId) => state.containsKey(mangaId);

  void addTo(String mangaId, LibrarySection section) {
    _save(<String, LibraryEntry>{
      ...state,
      mangaId: LibraryEntry(
        mangaId: mangaId,
        section: section,
        addedAt: DateTime.now(),
      ),
    });
  }

  void remove(String mangaId) {
    final Map<String, LibraryEntry> next = <String, LibraryEntry>{...state}
      ..remove(mangaId);
    _save(next);
  }

  void moveTo(String mangaId, LibrarySection section) {
    final LibraryEntry? entry = state[mangaId];
    if (entry == null || entry.section == section) return;
    _save(<String, LibraryEntry>{
      ...state,
      mangaId: entry.copyWith(section: section),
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

final libraryEntryProvider =
    Provider.family<LibraryEntry?, String>((Ref ref, String mangaId) {
  return ref.watch(libraryProvider)[mangaId];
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
    final Manga? manga = byId[entry.mangaId];
    if (manga != null) sections[entry.section]!.add(manga);
  }
  return sections;
});
