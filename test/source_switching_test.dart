import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mlord/core/domain/manga.dart';
import 'package:mlord/core/domain/manga_filter.dart';
import 'package:mlord/core/domain/source_ref.dart';
import 'package:mlord/core/storage/preferences_provider.dart';
import 'package:mlord/features/explore/application/explore_providers.dart';
import 'package:mlord/features/latest/application/latest_providers.dart';
import 'package:mlord/features/latest/domain/manga_meta.dart';
import 'package:mlord/features/library/application/library_providers.dart';
import 'package:mlord/features/library/data/in_memory_library_repository.dart';
import 'package:mlord/features/library/domain/library_section.dart';
import 'package:mlord/features/manga_details/application/manga_details_providers.dart';
import 'package:mlord/features/manga_details/domain/manga_chapter.dart';
import 'package:mlord/features/manga_details/domain/manga_details.dart';
import 'package:mlord/features/reader/domain/reader_page.dart';
import 'package:mlord/features/settings/application/settings_providers.dart';
import 'package:mlord/features/settings/domain/app_settings.dart';
import 'package:mlord/features/settings/domain/settings_repository.dart';
import 'package:mlord/features/sources/application/source_registry.dart';
import 'package:mlord/features/sources/application/sources_providers.dart';
import 'package:mlord/features/sources/domain/manga_source.dart';
import 'package:mlord/features/sources/domain/source_info.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSource implements MangaSource {
  _FakeSource(this.id, this.name, this.mangaId, this.title);

  final String id;
  final String name;
  final String mangaId;
  final String title;

  int pageCalls = 0;

  @override
  SourceInfo get info => SourceInfo(
    id: id,
    name: name,
    logoAsset: 'assets/sources/azora.png',
    homepage: 'https://example.invalid',
    language: 'ar',
  );

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders => const <String, String>{};

  Manga _item() => Manga(
    id: mangaId,
    title: title,
    coverUrl: '',
    genres: const <String>[],
    latestChapter: 1,
    updatedAt: null,
    isNew: false,
    description: '',
    releaseYear: null,
    rating: 0,
    status: MangaStatus.ongoing,
    sourceId: id,
  );

  @override
  Future<List<Manga>> getLatest({int page = 1}) async => <Manga>[_item()];

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async =>
      MangaMeta(id: mangaId, title: title);

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async => <Manga>[_item()];

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async =>
      <Manga>[_item()];

  @override
  Future<Manga?> fetchRandom() async => _item();

  @override
  Future<MangaFacets> fetchFacets() async =>
      const MangaFacets(genres: <String>[], years: <int>[]);

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async => MangaDetails(
    id: mangaId,
    title: title,
    alternativeTitle: '',
    coverUrl: '',
    backgroundUrl: '',
    rating: 0,
    releaseYear: 0,
    status: MangaStatus.ongoing,
    genres: const <String>[],
    description: '',
    author: '',
    artist: '',
    publisher: '',
    chapters: const <MangaChapter>[
      MangaChapter(number: 1, publishedAt: null),
    ],
  );

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async =>
      const <MangaChapter>[MangaChapter(number: 1, publishedAt: null)];

  @override
  Future<List<double>> getChapters(String mangaId) async => <double>[1];

  @override
  Future<List<ReaderPage>> getPages(
    String mangaId,
    double chapterNumber,
  ) async {
    pageCalls++;
    return <ReaderPage>[const ReaderPage(url: 'https://example.invalid/p.jpg')];
  }
}

class _MemorySettingsRepository implements SettingsRepository {
  _MemorySettingsRepository(this.value);

  AppSettings value;

  @override
  AppSettings read() => value;

  @override
  Future<void> write(AppSettings settings) async {
    value = settings;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every built-in source has a local logo asset and an id', () {
    for (final SourceInfo source in AppSources.all) {
      expect(source.id.trim(), isNotEmpty);
      expect(source.name.trim(), isNotEmpty);
      expect(source.language, 'ar');
      expect(
        File(source.logoAsset).existsSync(),
        isTrue,
        reason: 'missing logo ${source.logoAsset}',
      );
    }
    expect(SourceRegistry.instance.all, isEmpty);
    SourceRegistry.instance.registerDefaults();
    expect(SourceRegistry.instance.byId('teamx'), isNotNull);
    expect(SourceRegistry.instance.byId('mangatek'), isNotNull);
    expect(SourceRegistry.instance.byId('azora'), isNotNull);
    expect(SourceRegistry.instance.byId('kawiimanga'), isNotNull);
    expect(SourceRegistry.instance.byId('mangaswat'), isNotNull);
    expect(SourceRegistry.instance.byId('mangatime'), isNotNull);
  });

  test('disabled source works stay in the library and open from their source',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final _FakeSource sourceA = _FakeSource(
      'switching_a',
      'Source A',
      'work_a',
      'Work A',
    );
    final _FakeSource sourceB = _FakeSource(
      'switching_b',
      'Source B',
      'work_b',
      'Work B',
    );
    final SourceRegistry registry = SourceRegistry.instance..registerDefaults();
    registry
      ..register(sourceA)
      ..register(sourceB);
    final _MemorySettingsRepository settings = _MemorySettingsRepository(
      const AppSettings(activeSourceId: 'switching_a'),
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        settingsRepositoryProvider.overrideWithValue(settings),
        libraryRepositoryProvider.overrideWithValue(
          InMemoryLibraryRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(activeSourceProvider)?.info.id, 'switching_a');
    final LatestState latestA = await container.read(latestMangaProvider.future);
    expect(latestA.items.map((Manga m) => m.id), <String>['work_a']);

    container
        .read(libraryProvider.notifier)
        .addTo(
          'work_a',
          LibrarySection.reading,
          sourceId: 'switching_a',
          snapshot: sourceA._item(),
        );
    const String workKey = 'switching_a|work_a';
    expect(container.read(libraryKeysProvider), contains(workKey));

    // Switch to source B. Browsing uses B only.
    container.read(settingsProvider.notifier).setActiveSource('switching_b');
    expect(container.read(activeSourceIdProvider), 'switching_b');
    final LatestState latestB = await container.read(latestMangaProvider.future);
    expect(latestB.items.map((Manga m) => m.id), <String>['work_b']);
    expect(
      latestB.items.any((Manga m) => m.sourceId == 'switching_a'),
      isFalse,
    );
    final explore = await container.read(exploreProvider.future);
    expect(explore.items.map((Manga m) => m.id), <String>['work_b']);
    expect(explore.items.any((Manga m) => m.sourceId == 'switching_a'), isFalse);

    // The saved work stays in the library and still opens from source A.
    expect(container.read(libraryKeysProvider), contains(workKey));
    expect(registry.byId('switching_a'), isNotNull);
    final details = await container
        .read(detailsRepositoryProvider(workKey))
        .fetchDetails('work_a');
    expect(details.title, 'Work A');
    final ReaderPage page = (await sourceA.getPages('work_a', 1)).first;
    expect(page.url, isNotEmpty);
    expect(sourceA.pageCalls, 1);

    // The switch moved only one active source.
    final List<SourceEntry> entries = container.read(sourceEntriesProvider);
    expect(entries.where((SourceEntry entry) => entry.active).length, 1);
    expect(entries.first.info.id, 'switching_b');
    expect(mangaKey('switching_a', 'work_a'), workKey);
  });
}
