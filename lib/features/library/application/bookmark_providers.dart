import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../sync/application/sync_hooks.dart';
import '../../sync/domain/sync_models.dart';
import '../data/shared_prefs_bookmark_repository.dart';
import '../domain/bookmark.dart';

final Provider<SharedPrefsBookmarkRepository> bookmarkRepositoryProvider =
    Provider<SharedPrefsBookmarkRepository>(
  (Ref ref) => SharedPrefsBookmarkRepository(
    ref.watch(sharedPreferencesProvider),
  ),
);

class BookmarksNotifier extends Notifier<List<Bookmark>> {
  @override
  List<Bookmark> build() => ref.watch(bookmarkRepositoryProvider).read();

  void upsert(Bookmark bookmark) {
    final List<Bookmark> next = <Bookmark>[
      for (final Bookmark item in state)
        if (item.id != bookmark.id) item,
      bookmark,
    ];
    _save(next);
    SyncHooks.instance.localChange(SyncTable.bookmarks, bookmark.id);
  }

  void remove(String id) {
    final Bookmark? removed = state.where((Bookmark b) => b.id == id).firstOrNull;
    if (removed == null) return;
    _save(<Bookmark>[
      for (final Bookmark item in state)
        if (item.id != id) item,
    ]);
    SyncHooks.instance.localChange(
      SyncTable.bookmarks,
      id,
      removedBookmark: removed,
    );
  }

  /// Replaces the list from a pulled cloud snapshot without queueing rows.
  void applySyncedAll(List<Bookmark> bookmarks) {
    _save(bookmarks);
  }

  void _save(List<Bookmark> items) {
    ref.read(bookmarkRepositoryProvider).write(items);
    state = items;
  }
}

final NotifierProvider<BookmarksNotifier, List<Bookmark>> bookmarksProvider =
    NotifierProvider<BookmarksNotifier, List<Bookmark>>(BookmarksNotifier.new);
