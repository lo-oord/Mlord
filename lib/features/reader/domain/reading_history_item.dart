/// One chapter opening in the local reading history.
class ReadingHistoryItem {
  const ReadingHistoryItem({
    required this.id,
    required this.sourceId,
    required this.mangaId,
    required this.chapterId,
    required this.chapterNumber,
    required this.readAt,
    required this.clientUpdatedAt,
  });

  factory ReadingHistoryItem.fromJson(Map<String, Object?> json) {
    return ReadingHistoryItem(
      id: json['id'] as String? ?? '',
      sourceId: json['sourceId'] as String? ?? '',
      mangaId: json['mangaId'] as String? ?? '',
      chapterId: json['chapterId'] as String? ?? '',
      chapterNumber: (json['chapterNumber'] as num?)?.toDouble(),
      readAt: DateTime.tryParse(json['readAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      clientUpdatedAt:
          DateTime.tryParse(json['clientUpdatedAt'] as String? ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  final String id;
  final String sourceId;
  final String mangaId;
  final String chapterId;
  final double? chapterNumber;
  final DateTime readAt;
  final DateTime clientUpdatedAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'sourceId': sourceId,
        'mangaId': mangaId,
        'chapterId': chapterId,
        'chapterNumber': chapterNumber,
        'readAt': readAt.toUtc().toIso8601String(),
        'clientUpdatedAt': clientUpdatedAt.toUtc().toIso8601String(),
      };
}
