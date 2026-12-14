import 'library_section.dart';

class LibraryEntry {
  const LibraryEntry({
    required this.mangaId,
    required this.section,
    required this.addedAt,
  });

  factory LibraryEntry.fromJson(Map<String, Object?> json) {
    final String sectionName = json['section'] as String? ?? '';
    return LibraryEntry(
      mangaId: json['mangaId'] as String? ?? '',
      section: LibrarySection.values.firstWhere(
        (LibrarySection value) => value.name == sectionName,
        orElse: () => LibrarySection.planned,
      ),
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final String mangaId;
  final LibrarySection section;
  final DateTime addedAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'mangaId': mangaId,
        'section': section.name,
        'addedAt': addedAt.toIso8601String(),
      };

  LibraryEntry copyWith({LibrarySection? section, DateTime? addedAt}) {
    return LibraryEntry(
      mangaId: mangaId,
      section: section ?? this.section,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
