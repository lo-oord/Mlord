import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../settings/application/settings_providers.dart';
import '../data/shared_prefs_notification_repository.dart';
import '../domain/notification_item.dart';
import '../domain/notification_repository.dart';

final Provider<NotificationRepository> notificationRepositoryProvider =
    Provider<NotificationRepository>(
  (Ref ref) => SharedPrefsNotificationRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

class NotificationsNotifier extends Notifier<List<NotificationItem>> {
  @override
  List<NotificationItem> build() =>
      ref.watch(notificationRepositoryProvider).read();

  /// Reads the stored list again, for items saved by the background worker.
  void reload() {
    state = ref.read(notificationRepositoryProvider).read();
  }

  /// Saves a notification only when the matching settings switch allows it.
  void add(NotificationItem item) {
    final settings = ref.read(settingsProvider);
    if (!settings.notificationsEnabled) return;
    final bool allowed = switch (item.type) {
      NotificationType.newChapter => settings.notifyNewChapters,
      NotificationType.appUpdate => settings.notifyUpdates,
      NotificationType.system => true,
    };
    if (!allowed) return;

    _save(<NotificationItem>[
      item,
      ...state.where((NotificationItem existing) => existing.id != item.id),
    ]..sort((NotificationItem a, NotificationItem b) =>
        b.createdAt.compareTo(a.createdAt)));
  }

  void markRead(String id) {
    _save(<NotificationItem>[
      for (final NotificationItem item in state)
        item.id == id ? item.copyWith(isRead: true) : item,
    ]);
  }

  void markAllRead() {
    _save(<NotificationItem>[
      for (final NotificationItem item in state)
        item.isRead ? item : item.copyWith(isRead: true),
    ]);
  }

  void remove(String id) {
    _save(<NotificationItem>[
      for (final NotificationItem item in state)
        if (item.id != id) item,
    ]);
  }

  void restore(NotificationItem item) {
    _save(<NotificationItem>[
      ...state.where((NotificationItem existing) => existing.id != item.id),
      item,
    ]..sort((NotificationItem a, NotificationItem b) =>
        b.createdAt.compareTo(a.createdAt)));
  }

  void clear() => _save(const <NotificationItem>[]);

  void _save(List<NotificationItem> items) {
    ref.read(notificationRepositoryProvider).write(items);
    state = items;
  }
}

final NotifierProvider<NotificationsNotifier, List<NotificationItem>>
    notificationsProvider =
    NotifierProvider<NotificationsNotifier, List<NotificationItem>>(
  NotificationsNotifier.new,
);

final Provider<int> unreadNotificationsProvider = Provider<int>((Ref ref) {
  return ref
      .watch(notificationsProvider)
      .where((NotificationItem item) => !item.isRead)
      .length;
});
