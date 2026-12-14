import 'reader_page.dart';

/// Source of chapter numbers and page images.
///
/// The reader only talks to this interface, so a real backend can replace the
/// mock without touching any widget.
abstract interface class ReaderRepository {
  /// Chapter numbers of one manga, ascending.
  Future<List<double>> getChapters(String mangaId);

  /// Pages of one chapter, in reading order.
  Future<List<ReaderPage>> getPages(String mangaId, double chapterNumber);
}
