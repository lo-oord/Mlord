import 'notification_item.dart';

abstract interface class NotificationRepository {
  List<NotificationItem> read();

  Future<void> write(List<NotificationItem> items);

  /// Helper for real sources: appends and stores one notification.
  Future<void> append(NotificationItem item);
}
