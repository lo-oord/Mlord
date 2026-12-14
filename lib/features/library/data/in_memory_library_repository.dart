import '../domain/library_entry.dart';
import '../domain/library_repository.dart';

/// In-memory storage used by tests; the app uses the shared preferences one.
class InMemoryLibraryRepository implements LibraryRepository {
  final Map<String, LibraryEntry> _entries = <String, LibraryEntry>{};
  Map<String, Set<int>> _progress = <String, Set<int>>{};

  @override
  Map<String, LibraryEntry> read() => Map<String, LibraryEntry>.of(_entries);

  @override
  Future<void> write(Map<String, LibraryEntry> entries) async {
    _entries
      ..clear()
      ..addAll(entries);
  }

  @override
  Map<String, Set<int>> readProgress() =>
      <String, Set<int>>{
        for (final MapEntry<String, Set<int>> entry in _progress.entries)
          entry.key: <int>{...entry.value},
      };

  @override
  Future<void> writeProgress(Map<String, Set<int>> progress) async {
    _progress = <String, Set<int>>{
      for (final MapEntry<String, Set<int>> entry in progress.entries)
        entry.key: <int>{...entry.value},
    };
  }
}
