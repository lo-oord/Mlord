import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/source_ref.dart';
import 'library_providers.dart';

/// Chapters the user opened, per work key (`sourceId|mangaId`).
class ReadChaptersNotifier extends Notifier<Map<String, Set<double>>> {
  @override
  Map<String, Set<double>> build() {
    final Map<String, Set<double>> stored = ref
        .watch(libraryRepositoryProvider)
        .readProgress();
    // Old installs keyed by the local id only; those rows belong to the first
    // source, so the read state survives the migration.
    return <String, Set<double>>{
      for (final MapEntry<String, Set<double>> entry in stored.entries)
        (entry.key.contains(kKeySeparator)
                ? entry.key
                : mangaKey(LibraryEntryDefaults.sourceId, entry.key)):
            entry.value,
    };
  }

  void markRead(String mangaId, double chapterNumber, {String sourceId = ''}) {
    final String key = mangaKey(sourceId, mangaId);
    final Set<double> current = state[key] ?? const <double>{};
    _save(<String, Set<double>>{
      ...state,
      key: <double>{...current, chapterNumber},
    });
  }

  /// Replaces the read chapters of one work. Used by multi-select actions.
  void setChapters(String key, Set<double> chapters) {
    final Map<String, Set<double>> next = <String, Set<double>>{...state};
    if (chapters.isEmpty) {
      next.remove(key);
    } else {
      next[key] = <double>{...chapters};
    }
    _save(next);
  }

  void clear(String key) {
    final Map<String, Set<double>> next = <String, Set<double>>{...state}
      ..remove(key);
    _save(next);
  }

  void _save(Map<String, Set<double>> progress) {
    ref.read(libraryRepositoryProvider).writeProgress(progress);
    state = progress;
  }
}

final NotifierProvider<ReadChaptersNotifier, Map<String, Set<double>>>
readChaptersProvider =
    NotifierProvider<ReadChaptersNotifier, Map<String, Set<double>>>(
      ReadChaptersNotifier.new,
    );

final readChaptersForProvider = Provider.family<Set<double>, String>((
  Ref ref,
  String key,
) {
  return ref.watch(readChaptersProvider)[key] ?? const <double>{};
});

/// Highest chapter the user reached, or null when nothing was read.
final lastReadChapterProvider = Provider.family<double?, String>((
  Ref ref,
  String key,
) {
  final Set<double> read = ref.watch(readChaptersForProvider(key));
  if (read.isEmpty) return null;
  return read.reduce((double a, double b) => a > b ? a : b);
});
