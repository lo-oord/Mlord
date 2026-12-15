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
    this.chapterCount = 0,
    this.sourceId = '',
  });

  final String id;

  /// Id of the source this work belongs to, set by the source layer.
  final String sourceId;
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

  /// Total chapters when the source prints it in the list. Zero when unknown.
  final int chapterCount;

  Manga copyWith({
    String? title,
    String? coverUrl,
    List<String>? genres,
    double? latestChapter,
    DateTime? updatedAt,
    bool? isNew,
    String? description,
    int? releaseYear,
    double? rating,
    MangaStatus? status,
    int? chapterCount,
    String? sourceId,
  }) {
    return Manga(
      id: id,
      title: title ?? this.title,
      coverUrl: coverUrl ?? this.coverUrl,
      genres: genres ?? this.genres,
      latestChapter: latestChapter ?? this.latestChapter,
      updatedAt: updatedAt ?? this.updatedAt,
      isNew: isNew ?? this.isNew,
      description: description ?? this.description,
      releaseYear: releaseYear ?? this.releaseYear,
      rating: rating ?? this.rating,
      status: status ?? this.status,
      chapterCount: chapterCount ?? this.chapterCount,
      sourceId: sourceId ?? this.sourceId,
    );
  }

  /// A chapter is fresh when it is new and less than 24 hours old.
  bool get isFresh {
    final DateTime? date = updatedAt;
    return isNew && date != null
        ? DateTime.now().difference(date) < const Duration(hours: 24)
        : isNew;
  }
}
