/// Saved place of one manga in the reader.
class ReaderProgress {
  const ReaderProgress({
    required this.chapter,
    required this.page,
    required this.pageCount,
    required this.progress,
    required this.updatedAt,
  });

  factory ReaderProgress.fromJson(Map<String, Object?> json) {
    return ReaderProgress(
      chapter: json['chapter'] as int? ?? 1,
      page: json['page'] as int? ?? 0,
      pageCount: json['pageCount'] as int? ?? 0,
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final int chapter;
  final int page;
  final int pageCount;
  final double progress;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'chapter': chapter,
        'page': page,
        'pageCount': pageCount,
        'progress': progress,
        'updatedAt': updatedAt.toIso8601String(),
      };
}
