import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notification_item.dart';
import '../domain/notification_repository.dart';

class SharedPrefsNotificationRepository implements NotificationRepository {
  SharedPrefsNotificationRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'notifications.items';

  @override
  List<NotificationItem> read() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const <NotificationItem>[];
    try {
      final List<dynamic> data = jsonDecode(raw) as List<dynamic>;
      return <NotificationItem>[
        for (final Object? value in data)
          if (value is Map<String, dynamic>)
            NotificationItem.fromJson(value.cast<String, Object?>()),
      ]..sort((NotificationItem a, NotificationItem b) =>
          b.createdAt.compareTo(a.createdAt));
    } on FormatException {
      return const <NotificationItem>[];
    }
  }

  @override
  Future<void> append(NotificationItem item) async {
    final List<NotificationItem> items = <NotificationItem>[
      item,
      ...read().where((NotificationItem existing) => existing.id != item.id),
    ]..sort((NotificationItem a, NotificationItem b) =>
        b.createdAt.compareTo(a.createdAt));
    await write(items);
  }

  @override
  Future<void> write(List<NotificationItem> items) async {
    final String raw = jsonEncode(<Object?>[
      for (final NotificationItem item in items) item.toJson(),
    ]);
    await _prefs.setString(_key, raw);
  }
}
