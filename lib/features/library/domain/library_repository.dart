import 'library_entry.dart';

/// Storage for the user library and reading progress.
abstract interface class LibraryRepository {
  Map<String, LibraryEntry> read();

  Future<void> write(Map<String, LibraryEntry> entries);

  Map<String, Set<double>> readProgress();

  Future<void> writeProgress(Map<String, Set<double>> progress);
}
