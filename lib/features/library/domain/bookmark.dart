/// A saved place inside a chapter. Rows are synced through the bookmarks
/// table; deletion keeps a tombstone in the outbox payload.
class Bookmark {
  const Bookmark({
    required this.id,
    required this.sourceId,
    required this.mangaId,
    required this.chapterId,
    required this.pageIndex,
    this.note,
    required this.createdAt,
    required this.clientUpdatedAt,
  });

  factory Bookmark.fromJson(Map<String, Object?> json) {
    return Bookmark(
      id: json['id'] as String? ?? '',
      sourceId: json['sourceId'] as String? ?? '',
      mangaId: json['mangaId'] as String? ?? '',
      chapterId: json['chapterId'] as String? ?? '',
      pageIndex: (json['pageIndex'] as num?)?.toInt() ?? 0,
      note: json['note'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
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
  final int pageIndex;
  final String? note;
  final DateTime createdAt;
  final DateTime clientUpdatedAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'sourceId': sourceId,
        'mangaId': mangaId,
        'chapterId': chapterId,
        'pageIndex': pageIndex,
        'note': note,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'clientUpdatedAt': clientUpdatedAt.toUtc().toIso8601String(),
      };
}
