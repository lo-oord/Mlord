import 'manga_status.dart';

class Manga {
  const Manga({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.genres,
    required this.latestChapter,
    required this.updatedAt,
    required this.isNew,
    required this.description,
    required this.releaseYear,
    required this.rating,
    required this.status,
  });

  final String id;
  final String title;
  final String coverUrl;
  final List<String> genres;
  final int latestChapter;
  final DateTime updatedAt;
  final bool isNew;
  final String description;
  final int releaseYear;
  final double rating;
  final MangaStatus status;

  /// A chapter is fresh when it is new and less than 24 hours old.
  bool get isFresh =>
      isNew && DateTime.now().difference(updatedAt) < const Duration(hours: 24);
}
