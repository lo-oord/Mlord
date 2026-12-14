import '../../../core/domain/manga_status.dart';
import 'manga_chapter.dart';

export '../../../core/domain/manga_status.dart';

class MangaDetails {
  const MangaDetails({
    required this.id,
    required this.title,
    required this.alternativeTitle,
    required this.coverUrl,
    required this.backgroundUrl,
    required this.rating,
    required this.releaseYear,
    required this.status,
    required this.genres,
    required this.description,
    required this.author,
    required this.artist,
    required this.publisher,
    required this.chapters,
  });

  final String id;
  final String title;
  final String alternativeTitle;
  final String coverUrl;
  final String backgroundUrl;
  final double rating;
  final int releaseYear;
  final MangaStatus status;
  final List<String> genres;
  final String description;
  final String author;
  final String artist;
  final String publisher;
  final List<MangaChapter> chapters;
}
