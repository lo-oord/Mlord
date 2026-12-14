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

  /// Number of the newest chapter, as printed by the source.
  final double latestChapter;

  /// Last update time, when the source publishes it.
  final DateTime? updatedAt;
  final bool isNew;
  final String description;

  /// First release year, when the source lists it.
  final int? releaseYear;

  /// Rating out of five. Zero means the source has no rating yet.
  final double rating;

  /// Null when the source does not show the status in this list.
  final MangaStatus? status;

  /// A chapter is fresh when it is new and less than 24 hours old.
  bool get isFresh {
    final DateTime? date = updatedAt;
    return isNew && date != null
        ? DateTime.now().difference(date) < const Duration(hours: 24)
        : isNew;
  }
}
