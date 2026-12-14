class MangaChapter {
  const MangaChapter({
    required this.number,
    required this.publishedAt,
    this.title,
    this.thumbnailUrl,
  });

  final int number;
  final DateTime publishedAt;
  final String? title;
  final String? thumbnailUrl;
}
