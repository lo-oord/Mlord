import 'package:material_ui/material_ui.dart';

import '../../domain/reader_page.dart';
import '../../domain/reader_session.dart';
import '../reader_metrics.dart';
import '../reader_offsets.dart';
import '../reader_palette.dart';
import 'reader_chapter_divider.dart';
import 'reader_page_image.dart';
import 'reader_status_cards.dart';
import 'reader_zoom_view.dart';

/// Vertical, continuous list of the pages of all loaded chapters.
///
/// The empty sliver behind [centerKey] is the scroll anchor: a chapter added
/// above it never moves the content below, so the reader never jumps.
class ReaderPagesView extends StatelessWidget {
  const ReaderPagesView({
    required this.state,
    required this.metrics,
    required this.palette,
    required this.scrollController,
    required this.centerKey,
    required this.knownHeights,
    required this.showDivider,
    required this.zoomed,
    required this.onPosition,
    required this.onHeight,
    required this.onRetry,
    required this.onBackToDetails,
    required this.onZoomChanged,
    super.key,
  });

  final ReaderState state;
  final ReaderMetrics metrics;
  final ReaderPalette palette;
  final ScrollController scrollController;
  final GlobalKey centerKey;
  final Map<double, double> knownHeights;
  final bool showDivider;
  final bool zoomed;

  final void Function(double chapter, int page, int pageCount, double progress)
  onPosition;
  final void Function(double chapter, double height) onHeight;
  final ValueChanged<double> onRetry;
  final VoidCallback onBackToDetails;
  final ValueChanged<bool> onZoomChanged;

  @override
  Widget build(BuildContext context) {
    for (final ReaderChapter chapter in state.chapters) {
      if (chapter.isLoaded) {
        onHeight(chapter.number, _heightOf(chapter));
      }
    }

    final List<Widget> before = <Widget>[];
    final List<Widget> after = <Widget>[];

    for (final ReaderChapter chapter in state.chapters) {
      final Widget sliver = _chapterSliver(chapter);
      if (chapter.number < state.anchorChapter) {
        before.add(sliver);
      } else {
        after.add(sliver);
      }
    }

    final double? lastNumber = state.chapterNumbers.isEmpty
        ? null
        : state.chapterNumbers.last;
    final bool showEnd =
        lastNumber != null &&
        state.chapters.any(
          (ReaderChapter chapter) =>
              chapter.number == lastNumber && chapter.isLoaded,
        );

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification is ScrollUpdateNotification) {
          _reportPosition(notification.metrics);
        }
        return false;
      },
      child: CustomScrollView(
        controller: scrollController,
        center: centerKey,
        physics: zoomed
            ? const NeverScrollableScrollPhysics()
            : const ClampingScrollPhysics(),
        slivers: <Widget>[
          ...before,
          SliverToBoxAdapter(
            key: centerKey,
            child: const SizedBox(height: 0, width: double.infinity),
          ),
          ...after,
          if (showEnd)
            SliverToBoxAdapter(
              child: ReaderEndCard(
                palette: palette,
                onBackToDetails: onBackToDetails,
              ),
            ),
        ],
      ),
    );
  }

  ReaderOffsets _offsets() => ReaderOffsets(
    chapters: state.chapters,
    anchorChapter: state.anchorChapter,
    metrics: metrics,
    showDivider: showDivider,
    knownHeights: knownHeights,
  );

  double _heightOf(ReaderChapter chapter) {
    final List<ReaderPage>? pages = chapter.pages;
    if (pages == null) return knownHeights[chapter.number] ?? 132;
    double total = 0;
    for (final ReaderPage page in pages) {
      total += metrics.heightOf(page);
    }
    if (showDivider && pages.isNotEmpty) total += ReaderMetrics.dividerHeight;
    return total;
  }

  void _reportPosition(ScrollMetrics scroll) {
    final ReaderHit? hit = _offsets().hitTest(
      scroll.pixels + scroll.viewportDimension / 2,
    );
    if (hit == null) return;
    onPosition(hit.chapter, hit.page, hit.pageCount, hit.progress);
  }

  Widget _chapterSliver(ReaderChapter chapter) {
    final List<ReaderPage>? pages = chapter.pages;

    if (chapter.failed) {
      return SliverToBoxAdapter(
        child: ReaderChapterError(
          palette: palette,
          notDownloaded: chapter.notDownloaded,
          onRetry: () => onRetry(chapter.number),
        ),
      );
    }
    if (pages == null) {
      return SliverToBoxAdapter(
        child: chapter.loading
            ? ReaderChapterLoading(palette: palette)
            : SizedBox(height: knownHeights[chapter.number] ?? 132),
      );
    }
    if (pages.isEmpty) {
      return SliverToBoxAdapter(child: ReaderEmptyChapter(palette: palette));
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          if (index >= pages.length) {
            return ReaderChapterDivider(
              number: chapter.number,
              palette: palette,
            );
          }
          final ReaderPage page = pages[index];
          final List<String> ahead = <String>[
            for (int i = index + 1; i < pages.length && i <= index + 5; i++)
              pages[i].url,
          ];

          return RepaintBoundary(
            key: ValueKey<String>(page.url),
            child: ReaderZoomView(
              onZoomChanged: onZoomChanged,
              child: ReaderPageImage(
                page: page,
                height: metrics.heightOf(page),
                metrics: metrics,
                palette: palette,
                precacheUrls: ahead,
              ),
            ),
          );
        },
        childCount: pages.length + (showDivider ? 1 : 0),
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
      ),
    );
  }
}
