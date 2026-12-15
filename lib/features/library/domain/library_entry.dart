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
        'section': section.name,
        'addedAt': addedAt.toIso8601String(),
      };

  LibraryEntry copyWith({LibrarySection? section, DateTime? addedAt}) {
    return LibraryEntry(
      mangaId: mangaId,
      sourceId: sourceId,
      title: title,
      coverUrl: coverUrl,
      latestChapter: latestChapter,
      rating: rating,
      section: section ?? this.section,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
