import '../domain/reader_progress.dart';

abstract interface class ReaderProgressRepository {
  Map<String, ReaderProgress> read();

  Future<void> write(Map<String, ReaderProgress> progress);
}
