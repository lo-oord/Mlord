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
    );
  }

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final String? mangaId;

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      mangaId: mangaId,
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
      };
}
