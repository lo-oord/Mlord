import '../../library/domain/bookmark.dart';
import '../../library/domain/library_entry.dart';
import '../domain/sync_models.dart';

/// Small global bridge from local notifiers to the active sync controller.
/// It stays silent for guests and when the sync controller is not attached.
class SyncHooks {
  SyncHooks._();

  static final SyncHooks instance = SyncHooks._();

  SyncChangeSink? _sink;

  void attach(SyncChangeSink sink) {
    _sink = sink;
  }

  void detach(SyncChangeSink sink) {
    if (identical(_sink, sink)) _sink = null;
  }

  void localChange(
    SyncTable table,
    String key, {
    LibraryEntry? removedEntry,
    Bookmark? removedBookmark,
    bool bumpStats = false,
  }) {
    _sink?.onLocalChange(
      table,
      key,
      removedEntry: removedEntry,
      removedBookmark: removedBookmark,
      bumpStats: bumpStats,
    );
  }
}

abstract interface class SyncChangeSink {
  void onLocalChange(
    SyncTable table,
    String key, {
    LibraryEntry? removedEntry,
    Bookmark? removedBookmark,
    bool bumpStats,
  });
}
