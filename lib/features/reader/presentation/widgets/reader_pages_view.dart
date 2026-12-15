import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/reader_aspect_cache.dart';
import '../../application/reader_prefetch.dart';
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
class ReaderPagesView extends ConsumerStatefulWidget {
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
  ConsumerState<ReaderPagesView> createState() => _ReaderPagesViewState();
}

class _ReaderPagesViewState extends ConsumerState<ReaderPagesView> {
  static const int _windowRadius = 6;
  String _focusSignature = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _warm());
  }

  @override
  void didUpdateWidget(covariant ReaderPagesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.version != widget.state.version ||
        oldWidget.scrollController != widget.scrollController) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _warm());
    }
  }

  ReaderOffsets _offsets(ReaderAspectCache aspects) => ReaderOffsets(
    chapters: widget.state.chapters,
    anchorChapter: widget.state.anchorChapter,
    metrics: widget.metrics,
    showDivider: widget.showDivider,
    knownHeights: widget.knownHeights,
    aspects: aspects,
  );

  double _heightOf(ReaderChapter chapter, ReaderAspectCache aspects) {
    final List<ReaderPage>? pages = chapter.pages;
    if (pages == null) return widget.knownHeights[chapter.number] ?? 132;
    double total = 0;
    for (final ReaderPage page in pages) {
      total += widget.metrics.heightOf(page, aspect: aspects.aspectOf(page.url));
    }
    if (widget.showDivider && pages.isNotEmpty) {
      total += ReaderMetrics.dividerHeight;
    }
    return total;
  }

  ReaderHit? _currentHit(ReaderAspectCache aspects) {
    final ScrollController controller = widget.scrollController;
    if (!controller.hasClients) return null;
    final ScrollPosition position = controller.position;
    return _offsets(
      aspects,
    ).hitTest(position.pixels + position.viewportDimension / 2);
  }

  void _reportPosition(ScrollMetrics scroll, ReaderAspectCache aspects) {
    final ReaderHit? hit = _offsets(
      aspects,
    ).hitTest(scroll.pixels + scroll.viewportDimension / 2);
    if (hit == null) return;
    widget.onPosition(hit.chapter, hit.page, hit.pageCount, hit.progress);
    _warm(hit: hit, aspectsCache: aspects);
  }

  /// Warms only the window of six pages around the reading position, nearest
  /// first. Pages outside that window are cancelled by [ReaderPrefetch.focus].
  void _warm({ReaderHit? hit, ReaderAspectCache? aspectsCache}) {
    if (!mounted) return;
    final ReaderAspectCache aspects =
        aspectsCache ?? ref.read(readerAspectCacheProvider);
    final ReaderHit? current = hit ?? _currentHit(aspects);
    if (current == null) return;
    final ReaderChapter? chapter = widget.state.chapter(current.chapter);
    final List<ReaderPage>? pages = chapter?.pages;
    if (chapter == null || pages == null || pages.isEmpty) return;

    final int radius = math.min(_windowRadius, pages.length - 1);
    final String signature =
        '${current.chapter}_${current.page}_${radius}_${widget.state.version}';
    if (signature == _focusSignature) return;
    _focusSignature = signature;

    final List<ReaderPage> ordered = <ReaderPage>[];
    final int center = current.page.clamp(0, pages.length - 1);
    for (int distance = 1; distance <= radius; distance++) {
      final int ahead = center + distance;
      if (ahead < pages.length) ordered.add(pages[ahead]);
      final int behind = center - distance;
      if (behind >= 0) ordered.add(pages[behind]);
    }
    final ReaderPage centerPage = pages[center];
    final ImageConfiguration configuration = createLocalImageConfiguration(
      context,
    );
    ref
        .read(readerPrefetchProvider)
        .focus(
          context: context,
          configuration: configuration,
          pages: <ReaderPage>[centerPage, ...ordered],
          memWidthOf: (ReaderPage page) =>
              widget.metrics.memCacheWidth(page),
        );
  }

  Widget _chapterSliver(
    BuildContext context,
    ReaderChapter chapter,
    ReaderAspectCache aspects,
  ) {
    final List<ReaderPage>? pages = chapter.pages;

    if (chapter.failed) {
      return SliverToBoxAdapter(
        child: ReaderChapterError(
          palette: widget.palette,
          notDownloaded: chapter.notDownloaded,
          onRetry: () => widget.onRetry(chapter.number),
        ),
      );
    }
    if (pages == null) {
      return SliverToBoxAdapter(
        child: chapter.loading
            ? ReaderChapterLoading(palette: widget.palette)
            : SizedBox(height: widget.knownHeights[chapter.number] ?? 132),
      );
    }
    if (pages.isEmpty) {
      return SliverToBoxAdapter(
        child: ReaderEmptyChapter(palette: widget.palette),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          if (index >= pages.length) {
            return ReaderChapterDivider(
              number: chapter.number,
              palette: widget.palette,
            );
          }
          final ReaderPage page = pages[index];
          return RepaintBoundary(
            key: ValueKey<String>('${chapter.number}_$index'),
            child: ReaderZoomView(
              onZoomChanged: widget.onZoomChanged,
              child: ReaderPageImage(
                page: page,
                metrics: widget.metrics,
                palette: widget.palette,
                pageNumber: index + 1,
                pageCount: pages.length,
              ),
            ),
          );
        },
        childCount: pages.length + (widget.showDivider ? 1 : 0),
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ReaderAspectCache aspects = ref.watch(readerAspectCacheProvider);

    for (final ReaderChapter chapter in widget.state.chapters) {
      if (chapter.isLoaded) {
        widget.onHeight(chapter.number, _heightOf(chapter, aspects));
      }
    }

    final List<Widget> before = <Widget>[];
    final List<Widget> after = <Widget>[];

    for (final ReaderChapter chapter in widget.state.chapters) {
      final Widget sliver = _chapterSliver(context, chapter, aspects);
      if (chapter.number < widget.state.anchorChapter) {
        before.add(sliver);
      } else {
        after.add(sliver);
      }
    }

    final double? lastNumber = widget.state.chapterNumbers.isEmpty
        ? null
        : widget.state.chapterNumbers.last;
    final bool showEnd =
        lastNumber != null &&
        widget.state.chapters.any(
          (ReaderChapter chapter) =>
              chapter.number == lastNumber && chapter.isLoaded,
        );

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification is ScrollUpdateNotification) {
          _reportPosition(notification.metrics, aspects);
        }
        return false;
      },
      child: CustomScrollView(
        controller: widget.scrollController,
        center: widget.centerKey,
        scrollCacheExtent: const ScrollCacheExtent.viewport(1.5),
        physics: widget.zoomed
            ? const NeverScrollableScrollPhysics()
            : const ClampingScrollPhysics(),
        slivers: <Widget>[
          ...before,
          SliverToBoxAdapter(
            key: widget.centerKey,
            child: const SizedBox(height: 0, width: double.infinity),
          ),
          ...after,
          if (showEnd)
            SliverToBoxAdapter(
              child: ReaderEndCard(
                palette: widget.palette,
                onBackToDetails: widget.onBackToDetails,
              ),
            ),
        ],
      ),
    );
  }
}
