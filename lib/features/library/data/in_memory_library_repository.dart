import '../domain/library_entry.dart';
import '../domain/library_repository.dart';

/// Session-only storage, lost when the app process ends.
class InMemoryLibraryRepository implements LibraryRepository {
  final Map<String, LibraryEntry> _entries = <String, LibraryEntry>{};

  @override
  Map<String, LibraryEntry> read() => Map<String, LibraryEntry>.of(_entries);

  @override
  void write(Map<String, LibraryEntry> entries) {
    _entries
      ..clear()
      ..addAll(entries);
  }
}
