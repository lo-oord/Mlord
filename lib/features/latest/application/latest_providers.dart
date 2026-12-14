import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:palette_generator_plus/palette_generator_plus.dart';

import '../../../core/domain/manga.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../domain/manga_repository.dart';

/// Follows the enabled sources: Team X when it is on, empty otherwise.
final Provider<MangaRepository> mangaRepositoryProvider =
    Provider<MangaRepository>((Ref ref) {
      if (ref.watch(activeSourceProvider) == null) {
        return const EmptyMangaRepository();
      }
      return ref.watch(teamXRepositoryProvider);
    });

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
latestMangaProvider = AsyncNotifierProvider<LatestMangaNotifier, List<Manga>>(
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

final mangaByIdProvider = Provider.family<Manga?, String>((Ref ref, String id) {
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
    final PaletteColor? color =
        palette.darkVibrantColor ??
        palette.vibrantColor ??
        palette.darkMutedColor ??
        palette.dominantColor;
    return color?.color;
  } on Object {
    return null;
  }
});
