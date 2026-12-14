import '../../../core/domain/manga_status.dart';

/// The extra facts that a list card needs but a catalogue page often omits.
///
/// The latest list and the search page only print the cover, title and one
/// chapter, so these fields come from the work page and are cached.
class MangaMeta {
  const MangaMeta({
    required this.id,
    this.title,
    this.coverUrl,
    this.genres = const <String>[],
    this.status,
    this.rating = 0,
    this.releaseYear,
    this.chapterCount,
    this.latestChapter,
    this.updatedAt,
  });

  final String id;
  final String? title;
  final String? coverUrl;
  final List<String> genres;
  final MangaStatus? status;

  /// Score on the same five point scale the app uses.
  final double rating;
  final int? releaseYear;

  /// Exact chapter count, or null when the work has several chapter pages.
  final int? chapterCount;
  final double? latestChapter;
  final DateTime? updatedAt;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'coverUrl': coverUrl,
    'genres': genres,
    'status': status?.name,
    'rating': rating,
    'releaseYear': releaseYear,
    'chapterCount': chapterCount,
    'latestChapter': latestChapter,
    'updatedAt': updatedAt?.millisecondsSinceEpoch,
  };

  static MangaMeta fromJson(Map<String, Object?> json) {
    return MangaMeta(
      id: json['id']! as String,
      title: json['title'] as String?,
      coverUrl: json['coverUrl'] as String?,
      genres: <String>[
        for (final Object? value
            in (json['genres'] as List<dynamic>? ?? const <dynamic>[]))
          if (value is String && value.isNotEmpty) value,
      ],
      status: MangaStatus.values
          .where((MangaStatus value) => value.name == json['status'])
          .firstOrNull,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
      chapterCount: (json['chapterCount'] as num?)?.toInt(),
      latestChapter: (json['latestChapter'] as num?)?.toDouble(),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (json['updatedAt']! as num).toInt(),
            ),
    );
  }
}
