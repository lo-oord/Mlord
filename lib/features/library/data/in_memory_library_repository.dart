import '../domain/library_entry.dart';
import '../domain/library_repository.dart';

/// In-memory storage used by tests; the app uses the shared preferences one.
class InMemoryLibraryRepository implements LibraryRepository {
  final Map<String, LibraryEntry> _entries = <String, LibraryEntry>{};
  Map<String, Set<double>> _progress = <String, Set<double>>{};

  @override
  Map<String, LibraryEntry> read() => Map<String, LibraryEntry>.of(_entries);

  @override
  Future<void> write(Map<String, LibraryEntry> entries) async {
    _entries
      ..clear()
      ..addAll(entries);
  }

  @override
  Map<String, Set<double>> readProgress() => <String, Set<double>>{
    for (final MapEntry<String, Set<double>> entry in _progress.entries)
      entry.key: <double>{...entry.value},
  };

  @override
  Future<void> writeProgress(Map<String, Set<double>> progress) async {
    _progress = <String, Set<double>>{
      for (final MapEntry<String, Set<double>> entry in progress.entries)
        entry.key: <double>{...entry.value},
    };
  }
}
