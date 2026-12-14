import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Saved manga, kept in memory for the current session.
class LibraryNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void toggle(String mangaId) {
    final Set<String> next = <String>{...state};
    if (!next.remove(mangaId)) next.add(mangaId);
    state = next;
  }

  bool contains(String mangaId) => state.contains(mangaId);
}

final NotifierProvider<LibraryNotifier, Set<String>> libraryProvider =
    NotifierProvider<LibraryNotifier, Set<String>>(LibraryNotifier.new);
