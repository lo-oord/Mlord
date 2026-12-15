enum NotificationType { newChapter, appUpdate, system }

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.mangaId,
    this.chapter,
  });

  factory NotificationItem.fromJson(Map<String, Object?> json) {
    final String typeName = json['type'] as String? ?? '';
    return NotificationItem(
      id: json['id'] as String? ?? '',
      type: NotificationType.values.firstWhere(
        (NotificationType type) => type.name == typeName,
        orElse: () => NotificationType.system,
      ),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isRead: json['isRead'] as bool? ?? false,
      mangaId: json['mangaId'] as String?,
      chapter: (json['chapter'] as num?)?.toDouble(),
    );
  }

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  /// Composite work key: `sourceId|mangaId`.
  final String? mangaId;

  /// Chapter that the notification opens, when it is a new chapter alert.
  final double? chapter;

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      mangaId: mangaId,
      chapter: chapter,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'type': type.name,
        'title': title,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
        'mangaId': mangaId,
        'chapter': chapter,
      };
}
