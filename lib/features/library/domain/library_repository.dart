import 'library_entry.dart';

/// Storage for the user library.
///
/// The in-memory version keeps data for the session only. A persistent
/// implementation can replace it without touching the notifier or screens.
abstract interface class LibraryRepository {
  Map<String, LibraryEntry> read();

  void write(Map<String, LibraryEntry> entries);
}
