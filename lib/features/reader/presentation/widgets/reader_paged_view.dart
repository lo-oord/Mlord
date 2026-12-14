import 'package:material_ui/material_ui.dart';

import '../../domain/reader_page.dart';
import '../../domain/reader_session.dart';
import '../../../settings/domain/app_settings.dart';
import '../reader_metrics.dart';
import '../reader_palette.dart';
import 'reader_page_image.dart';
import 'reader_status_cards.dart';
import 'reader_zoom_view.dart';

class _PagedEntry {
  const _PagedEntry({
    required this.chapter,
    required this.index,
    required this.page,
  });

  final double chapter;
  final int index;
  final ReaderPage page;
}

/// One page at a time, with the next chapter appended without a break.
class ReaderPagedView extends StatefulWidget {
  const ReaderPagedView({
    required this.state,
    required this.metrics,
    required this.palette,
    required this.direction,
    required this.initialChapter,
    required this.initialPage,
    required this.onPosition,
    required this.onRetry,
    required this.onBackToDetails,
    super.key,
  });

  final ReaderState state;
  final ReaderMetrics metrics;
  final ReaderPalette palette;
  final ReaderPageDirection direction;
  final double initialChapter;
  final int initialPage;

  final void Function(double chapter, int page, int pageCount, double progress)
  onPosition;
  final ValueChanged<double> onRetry;
  final VoidCallback onBackToDetails;

  @override
  State<ReaderPagedView> createState() => ReaderPagedViewState();
}

class ReaderPagedViewState extends State<ReaderPagedView> {
  /// Moves one page forward, used by the volume buttons.
  void next() => _go(1);

  /// Moves one page back, used by the volume buttons.
  void previous() => _go(-1);

  /// Jumps inside the current chapter, used by the progress slider.
  void jumpToFraction(double fraction) {
    final PageController? controller = _controller;
    final double? chapter = _chapter;
    if (controller == null || chapter == null) return;
    final List<ReaderPage> pages =
        widget.state.chapter(chapter)?.pages ?? const <ReaderPage>[];
    if (pages.isEmpty) return;
    final int page = (fraction * pages.length).floor().clamp(
      0,
      pages.length - 1,
    );
    final int target = _indexOf(_entries, chapter, page);
    if (target < 0) return;
    controller.jumpToPage(target);
  }

  PageController? _controller;
  double? _chapter;
  int? _page;
  bool _zoomed = false;
  String _signature = '';

  List<_PagedEntry> get _entries {
    final List<_PagedEntry> entries = <_PagedEntry>[];
    for (final ReaderChapter chapter in widget.state.chapters) {
      final List<ReaderPage>? pages = chapter.pages;
      if (pages == null) continue;
      for (int i = 0; i < pages.length; i++) {
        entries.add(
          _PagedEntry(chapter: chapter.number, index: i, page: pages[i]),
        );
      }
    }
    return entries;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  int _indexOf(List<_PagedEntry> entries, double chapter, int page) {
    for (int i = 0; i < entries.length; i++) {
      if (entries[i].chapter == chapter && entries[i].index == page) return i;
    }
    return -1;
  }

  PageController _ensureController(List<_PagedEntry> entries) {
    final PageController? existing = _controller;
    if (existing != null) return existing;

    final int wanted = _indexOf(
      entries,
      widget.initialChapter,
      widget.initialPage,
    );
    final PageController controller = PageController(
      initialPage: wanted < 0 ? 0 : wanted,
    );
    _chapter = entries.isEmpty ? null : entries[controller.initialPage].chapter;
    _page = entries.isEmpty ? null : entries[controller.initialPage].index;
    _controller = controller;
    return controller;
  }

  /// Keeps the same page in view when a chapter is added before it.
  void _keepPosition(List<_PagedEntry> entries) {
    final PageController? controller = _controller;
    final double? chapter = _chapter;
    final int? page = _page;
    if (controller == null || chapter == null || page == null) return;
    final int target = _indexOf(entries, chapter, page);
    if (target < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !controller.hasClients) return;
      if (controller.page?.round() != target) controller.jumpToPage(target);
    });
  }

  void _go(int delta) {
    final PageController? controller = _controller;
    if (controller == null) return;
    if (delta > 0) {
      controller.nextPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    } else {
      controller.previousPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<_PagedEntry> entries = _entries;
    if (entries.isEmpty) {
      final bool failed = widget.state.chapters.any(
        (ReaderChapter chapter) => chapter.failed,
      );
      return failed
          ? Center(
              child: ReaderChapterError(
                palette: widget.palette,
                onRetry: () => widget.onRetry(widget.initialChapter),
              ),
            )
          : ReaderChapterLoading(palette: widget.palette);
    }

    final PageController controller = _ensureController(entries);
    final String signature = entries
        .map((_PagedEntry entry) => '${entry.chapter}:${entry.index}')
        .join(',');
    if (signature != _signature) {
      _signature = signature;
      _keepPosition(entries);
    }

    final bool vertical = widget.direction == ReaderPageDirection.vertical;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final int firstDelta = vertical ? -1 : (rtl ? 1 : -1);
    final int total = entries.length;

    return Stack(
      children: <Widget>[
        PageView.builder(
          controller: controller,
          scrollDirection: vertical ? Axis.vertical : Axis.horizontal,
          reverse: widget.direction == ReaderPageDirection.rtl,
          physics: _zoomed
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          itemCount: total,
          onPageChanged: (int index) {
            final _PagedEntry entry = entries[index];
            _chapter = entry.chapter;
            _page = entry.index;
            final List<ReaderPage> pages =
                widget.state.chapter(entry.chapter)?.pages ??
                const <ReaderPage>[];
            widget.onPosition(
              entry.chapter,
              entry.index,
              pages.length,
              pages.isEmpty ? 0 : (entry.index + 1) / pages.length,
            );
          },
          itemBuilder: (BuildContext context, int index) {
            final _PagedEntry entry = entries[index];
            return ReaderZoomView(
              onZoomChanged: (bool zoomed) {
                if (zoomed == _zoomed) return;
                setState(() => _zoomed = zoomed);
              },
              child: ReaderPageImage(
                page: entry.page,
                forcedHeight: widget.metrics.size.height,
                metrics: widget.metrics,
                palette: widget.palette,
                boxFit: BoxFit.contain,
              ),
            );
          },
        ),
        if (!_zoomed)
          Positioned.fill(
            child: Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _go(firstDelta),
                    child: const SizedBox.expand(),
                  ),
                ),
                const Expanded(flex: 4, child: SizedBox.expand()),
                Expanded(
                  flex: 3,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _go(-firstDelta),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
