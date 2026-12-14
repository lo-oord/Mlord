class MangaChapter {
  const MangaChapter({
    required this.number,
    required this.publishedAt,
    this.title,
    this.thumbnailUrl,
  });

  /// Chapter number as printed by the source. Some sources use halves.
  final double number;
  final DateTime? publishedAt;
  final String? title;
  final String? thumbnailUrl;
}
