import 'library_entry.dart';

/// Storage for the user library and reading progress.
abstract interface class LibraryRepository {
  Map<String, LibraryEntry> read();

  Future<void> write(Map<String, LibraryEntry> entries);

  Map<String, Set<int>> readProgress();

  Future<void> writeProgress(Map<String, Set<int>> progress);
}
