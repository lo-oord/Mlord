import 'library_section.dart';

class LibraryEntry {
  const LibraryEntry({
    required this.mangaId,
    required this.section,
    required this.addedAt,
  });

  final String mangaId;
  final LibrarySection section;
  final DateTime addedAt;

  LibraryEntry copyWith({LibrarySection? section, DateTime? addedAt}) {
    return LibraryEntry(
      mangaId: mangaId,
      section: section ?? this.section,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
