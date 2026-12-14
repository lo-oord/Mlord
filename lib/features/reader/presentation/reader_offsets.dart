import '../application/reader_aspect_cache.dart';
import '../domain/reader_page.dart';
import '../domain/reader_session.dart';
import 'reader_metrics.dart';

class ReaderHit {
  const ReaderHit({
    required this.chapter,
    required this.page,
    required this.pageCount,
    required this.progress,
    required this.local,
  });

  final double chapter;
  final int page;
  final int pageCount;
  final double progress;

  /// Pixels from the first page of the chapter.
  final double local;
}

/// Page geometry of the loaded chapters, measured from the anchor chapter.
///
/// Heights are computed from the page sizes before any image arrives, so the
/// layout and the scroll math always agree.
class ReaderOffsets {
  ReaderOffsets({
    required this.chapters,
    required this.anchorChapter,
    required this.metrics,
    required this.showDivider,
    required this.knownHeights,
    this.aspects,
  });

  final List<ReaderChapter> chapters;
  final double anchorChapter;
  final ReaderMetrics metrics;
  final bool showDivider;
  final Map<double, double> knownHeights;

  /// Real image ratios, when the pages have been decoded before.
  final ReaderAspectCache? aspects;

  double _heightOfPage(ReaderPage page) =>
      metrics.heightOf(page, aspect: aspects?.aspectOf(page.url));

  double heightOf(ReaderChapter chapter) {
    final List<ReaderPage>? pages = chapter.pages;
    if (pages == null) return knownHeights[chapter.number] ?? 132;
    double total = 0;
    for (final ReaderPage page in pages) {
      total += _heightOfPage(page);
    }
    if (showDivider && pages.isNotEmpty) total += ReaderMetrics.dividerHeight;
    return total;
  }

  double heightOfNumber(double number) {
    for (final ReaderChapter chapter in chapters) {
      if (chapter.number == number) return heightOf(chapter);
    }
    return knownHeights[number] ?? 132;
  }

  /// Scroll offset of the first page of [number], relative to the anchor.
  double start(double number) {
    final int anchorIndex = chapters.indexWhere(
      (ReaderChapter c) => c.number == anchorChapter,
    );
    final int index = chapters.indexWhere(
      (ReaderChapter c) => c.number == number,
    );
    if (index < 0 || anchorIndex < 0) return 0;

    double offset = 0;
    if (index >= anchorIndex) {
      for (int i = anchorIndex; i < index; i++) {
        offset += heightOf(chapters[i]);
      }
    } else {
      for (int i = index; i < anchorIndex; i++) {
        offset -= heightOf(chapters[i]);
      }
    }
    return offset;
  }

  ReaderHit? hitTest(double pixels) {
    final int anchorIndex = chapters.indexWhere(
      (ReaderChapter c) => c.number == anchorChapter,
    );
    if (anchorIndex < 0) return null;

    final List<double> starts = <double>[];
    double cursor = 0;
    for (int i = 0; i < chapters.length; i++) {
      if (i > 0) cursor += heightOf(chapters[i - 1]);
      starts.add(cursor);
    }

    final double anchorShift = starts[anchorIndex];
    int index = 0;
    for (int i = 0; i < chapters.length; i++) {
      if (pixels >= starts[i] - anchorShift) index = i;
    }

    final ReaderChapter chapter = chapters[index];
    final List<ReaderPage>? pages = chapter.pages;
    if (pages == null || pages.isEmpty) return null;

    final double local = (pixels - (starts[index] - anchorShift)).clamp(
      0.0,
      heightOf(chapter),
    );
    double walked = 0;
    int page = 0;
    for (int i = 0; i < pages.length; i++) {
      final double height = _heightOfPage(pages[i]);
      if (local < walked + height) {
        page = i;
        break;
      }
      walked += height;
      page = i;
    }

    final double total = heightOf(chapter);
    return ReaderHit(
      chapter: chapter.number,
      page: page,
      pageCount: pages.length,
      progress: total <= 0 ? 0 : (local / total).clamp(0.0, 1.0),
      local: local,
    );
  }

  /// Scroll offset of [page] inside [chapter].
  double offsetOfPage(double chapter, int page) {
    double offset = start(chapter);
    for (final ReaderChapter item in chapters) {
      if (item.number != chapter) continue;
      final List<ReaderPage>? pages = item.pages;
      if (pages == null) return offset;
      for (int i = 0; i < page && i < pages.length; i++) {
        offset += _heightOfPage(pages[i]);
      }
      return offset;
    }
    return offset;
  }
}
