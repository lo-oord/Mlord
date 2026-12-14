import 'reader_page.dart';

/// One chapter inside the reader window.
class ReaderChapter {
  const ReaderChapter({
    required this.number,
    this.pages,
    this.loading = false,
    this.failed = false,
    this.notDownloaded = false,
  });

  final double number;
  final List<ReaderPage>? pages;
  final bool loading;
  final bool failed;

  /// True when the chapter is missing on disk and there is no network.
  final bool notDownloaded;

  bool get isLoaded => pages != null;

  ReaderChapter copyWith({
    List<ReaderPage>? pages,
    bool? loading,
    bool? failed,
    bool? notDownloaded,
  }) {
    return ReaderChapter(
      number: number,
      pages: pages ?? this.pages,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
      notDownloaded: notDownloaded ?? this.notDownloaded,
    );
  }
}

/// Content of one reader session. The scroll position is not part of it, so
/// scrolling never rebuilds the page list.
class ReaderState {
  const ReaderState({
    this.chapters = const <ReaderChapter>[],
    this.chapterNumbers = const <double>[],
    this.anchorChapter = 0,
    this.ready = false,
    this.failed = false,
    this.version = 0,
  });

  final List<ReaderChapter> chapters;
  final List<double> chapterNumbers;

  /// Chapter that sits at scroll offset zero. Fixed for the whole session.
  final double anchorChapter;
  final bool ready;
  final bool failed;

  /// Changes whenever the page content changes.
  final int version;

  bool get hasChapters => chapterNumbers.isNotEmpty;

  ReaderChapter? chapter(double number) {
    for (final ReaderChapter chapter in chapters) {
      if (chapter.number == number) return chapter;
    }
    return null;
  }

  double? previousChapter(double number) {
    final int index = chapterNumbers.indexOf(number);
    if (index <= 0) return null;
    return chapterNumbers[index - 1];
  }

  double? nextChapter(double number) {
    final int index = chapterNumbers.indexOf(number);
    if (index < 0 || index >= chapterNumbers.length - 1) return null;
    return chapterNumbers[index + 1];
  }

  ReaderState copyWith({
    List<ReaderChapter>? chapters,
    List<double>? chapterNumbers,
    double? anchorChapter,
    bool? ready,
    bool? failed,
    int? version,
  }) {
    return ReaderState(
      chapters: chapters ?? this.chapters,
      chapterNumbers: chapterNumbers ?? this.chapterNumbers,
      anchorChapter: anchorChapter ?? this.anchorChapter,
      ready: ready ?? this.ready,
      failed: failed ?? this.failed,
      version: version ?? this.version,
    );
  }
}
