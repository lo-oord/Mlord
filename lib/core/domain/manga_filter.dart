import 'manga_status.dart';

enum MangaSort { rating, newest, title }

class MangaFilter {
  const MangaFilter({
    this.genres = const <String>{},
    this.status,
    this.year,
    this.sort = MangaSort.newest,
  });

  final Set<String> genres;
  final MangaStatus? status;
  final int? year;
  final MangaSort sort;

  bool get isActive =>
      genres.isNotEmpty || status != null || year != null || sort != MangaSort.newest;

  MangaFilter copyWith({
    Set<String>? genres,
    MangaStatus? Function()? status,
    int? Function()? year,
    MangaSort? sort,
  }) {
    return MangaFilter(
      genres: genres ?? this.genres,
      status: status != null ? status() : this.status,
      year: year != null ? year() : this.year,
      sort: sort ?? this.sort,
    );
  }
}

class MangaFacets {
  const MangaFacets({required this.genres, required this.years});

  final List<String> genres;
  final List<int> years;
}
