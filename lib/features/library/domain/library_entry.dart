import '../../../core/domain/manga_status.dart';
import '../../../core/domain/source_ref.dart';
import 'library_section.dart';

/// One saved work. The snapshot keeps the tile readable with no network and
/// with its source disabled or gone.
class LibraryEntry {
  const LibraryEntry({
    required this.mangaId,
    required this.section,
    required this.addedAt,
    this.sourceId = '',
    this.title = '',
    this.coverUrl = '',
    this.latestChapter = 0,
    this.rating = 0,
    this.genres = const <String>[],
    this.status,
    this.releaseYear,
    this.chapterCount = 0,
  });

  factory LibraryEntry.fromJson(Map<String, Object?> json) {
    final String sectionName = json['section'] as String? ?? '';
    return LibraryEntry(
      mangaId: json['mangaId'] as String? ?? '',
      sourceId: json['sourceId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      coverUrl: json['coverUrl'] as String? ?? '',
      latestChapter: (json['latestChapter'] as num?)?.toDouble() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      genres: <String>[
        for (final Object? value
            in (json['genres'] as List<dynamic>? ?? const <dynamic>[]))
          if (value is String && value.isNotEmpty) value,
      ],
      status: MangaStatus.values
          .where((MangaStatus value) => value.name == json['status'])
          .firstOrNull,
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
      chapterCount: (json['chapterCount'] as num?)?.toInt() ?? 0,
      section: LibrarySection.values.firstWhere(
        (LibrarySection value) => value.name == sectionName,
        orElse: () => LibrarySection.planned,
      ),
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final String mangaId;
  final String sourceId;
  final String title;
  final String coverUrl;
  final double latestChapter;
  final double rating;
  final List<String> genres;
  final MangaStatus? status;
  final int? releaseYear;
  final int chapterCount;
  final LibrarySection section;
  final DateTime addedAt;

  String get key => mangaKey(sourceId, mangaId);

  Map<String, Object?> toJson() => <String, Object?>{
        'mangaId': mangaId,
        'sourceId': sourceId,
        'title': title,
        'coverUrl': coverUrl,
        'latestChapter': latestChapter,
        'rating': rating,
        'genres': genres,
        'status': status?.name,
        'releaseYear': releaseYear,
        'chapterCount': chapterCount,
        'section': section.name,
        'addedAt': addedAt.toIso8601String(),
      };

  /// True while the saved copy still misses what a full tile needs.
  bool get needsSnapshot =>
      title.isEmpty ||
      genres.isEmpty ||
      status == null ||
      releaseYear == null ||
      chapterCount == 0;

  LibraryEntry copyWith({LibrarySection? section, DateTime? addedAt}) {
    return LibraryEntry(
      mangaId: mangaId,
      sourceId: sourceId,
      title: title,
      coverUrl: coverUrl,
      latestChapter: latestChapter,
      rating: rating,
      genres: genres,
      status: status,
      releaseYear: releaseYear,
      chapterCount: chapterCount,
      section: section ?? this.section,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
