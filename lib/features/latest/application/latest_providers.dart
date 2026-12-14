import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:palette_generator/palette_generator.dart';

import '../data/mock_manga_repository.dart';
import '../domain/manga.dart';
import '../domain/manga_repository.dart';

final Provider<MangaRepository> mangaRepositoryProvider =
    Provider<MangaRepository>((ref) => const MockMangaRepository());

class LatestMangaNotifier extends AsyncNotifier<List<Manga>> {
  @override
  Future<List<Manga>> build() {
    return ref.watch(mangaRepositoryProvider).fetchLatestManga();
  }

  /// Keeps the current list on screen while the pull-to-refresh runs.
  Future<void> refresh() async {
    final MangaRepository repository = ref.read(mangaRepositoryProvider);
    try {
      state = AsyncData<List<Manga>>(await repository.fetchLatestManga());
    } on Object catch (error, stackTrace) {
      state = AsyncError<List<Manga>>(error, stackTrace);
    }
  }
}

final AsyncNotifierProvider<LatestMangaNotifier, List<Manga>>
    latestMangaProvider =
    AsyncNotifierProvider<LatestMangaNotifier, List<Manga>>(
  LatestMangaNotifier.new,
);

/// Up to seven covers shown in the hero carousel.
final Provider<List<Manga>> featuredMangaProvider = Provider<List<Manga>>((
  Ref ref,
) {
  final List<Manga>? items = ref.watch(latestMangaProvider).value;
  if (items == null) return const <Manga>[];
  return items.take(7).toList(growable: false);
});

Manga? _findById(List<Manga> items, String id) {
  for (final Manga manga in items) {
    if (manga.id == id) return manga;
  }
  return null;
}

final mangaByIdProvider = Provider.family<Manga?, String>((
  Ref ref,
  String id,
) {
  return _findById(ref.watch(latestMangaProvider).value ?? const <Manga>[], id);
});

class HeroIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final NotifierProvider<HeroIndexNotifier, int> heroIndexProvider =
    NotifierProvider<HeroIndexNotifier, int>(HeroIndexNotifier.new);

/// Dominant cover color used for the soft backdrop gradient.
final coverPaletteProvider = FutureProvider.family<Color?, String>((
  Ref ref,
  String coverUrl,
) async {
  try {
    final PaletteGenerator palette = await PaletteGenerator.fromImageProvider(
      CachedNetworkImageProvider(coverUrl),
      size: const Size(96, 144),
      maximumColorCount: 8,
    );
    final PaletteColor? color = palette.darkVibrantColor ??
        palette.vibrantColor ??
        palette.darkMutedColor ??
        palette.dominantColor;
    return color?.color;
  } on Object {
    return null;
  }
});

class LibraryNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void toggle(String mangaId) {
    final Set<String> next = <String>{...state};
    if (!next.remove(mangaId)) next.add(mangaId);
    state = next;
  }

  bool contains(String mangaId) => state.contains(mangaId);
}

final NotifierProvider<LibraryNotifier, Set<String>> libraryProvider =
    NotifierProvider<LibraryNotifier, Set<String>>(LibraryNotifier.new);
