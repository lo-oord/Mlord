import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../manga_details/application/manga_details_providers.dart';
import '../../sources/application/sources_providers.dart';
import '../../../core/domain/source_ref.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../application/reader_aspect_cache.dart';
import '../application/reader_controller.dart';
import '../application/reader_progress_providers.dart';
import '../application/reading_time_providers.dart';
import '../domain/reader_progress.dart';
import '../domain/reader_session.dart';
import 'reader_metrics.dart';
import 'reader_offsets.dart';
import 'reader_palette.dart';
import 'widgets/reader_bottom_bar.dart';
import 'widgets/reader_paged_view.dart';
import 'widgets/reader_pages_view.dart';
import 'widgets/reader_sheets.dart';
import 'widgets/reader_top_bar.dart';

/// Full screen reader. The chrome is hidden by default, the pages scroll
/// without breaks and the next chapter joins the current one directly.
class ReaderPageScreen extends ConsumerStatefulWidget {
  const ReaderPageScreen({
    required this.mangaId,
    required this.chapterNumber,
    this.sourceId = '',
    super.key,
  });

  final String mangaId;
  final String sourceId;
  final double chapterNumber;

  @override
  ConsumerState<ReaderPageScreen> createState() => _ReaderPageScreenState();
}

class _ReaderPageScreenState extends ConsumerState<ReaderPageScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final ReaderArgs _args = ReaderArgs(
    sourceId: _sourceId,
    mangaId: widget.mangaId,
    chapterNumber: widget.chapterNumber,
  );

  late final String _sourceId = widget.sourceId.isEmpty
      ? (ref.read(activeSourceProvider)?.info.id ?? '')
      : widget.sourceId;
  late final String _workKey = mangaKey(_sourceId, widget.mangaId);

  final GlobalKey _centerKey = GlobalKey(debugLabel: 'reader-center');
  final GlobalKey<ReaderPagedViewState> _pagedKey =
      GlobalKey<ReaderPagedViewState>();
  final Map<double, double> _heights = <double, double>{};

  final ValueNotifier<double> _chapter = ValueNotifier<double>(0);
  final ValueNotifier<int> _page = ValueNotifier<int>(0);
  final ValueNotifier<int> _pageCount = ValueNotifier<int>(0);
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);

  late final AnimationController _chrome = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  late final Animation<double> _chromeCurve = CurvedAnimation(
    parent: _chrome,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  ScrollController? _scroll;
  ReaderMetrics? _metrics;
  Timer? _hideTimer;
  Timer? _saveTimer;
  Timer? _tickTimer;

  DateTime _lastActivity = DateTime.now();
  int _pendingSeconds = 0;
  int _initialPage = 0;
  bool _zoomed = false;
  bool _sheetOpen = false;
  bool _restored = false;
  bool _active = true;
  bool _volumeEnabled = false;
  double _volumeLevel = 0;
  StreamSubscription<double>? _volumeSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _chapter.value = widget.chapterNumber;

    final ReaderProgress? saved = ref.read(
      readerProgressProvider,
    )[_workKey];
    _initialPage = saved != null && saved.chapter == widget.chapterNumber
        ? saved.page
        : 0;

    final AppSettings settings = ref.read(settingsProvider);
    _syncWakelock(settings.readerKeepAwake);
    _syncVolume(settings.readerVolumeKeys);
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _hideTimer?.cancel();
    _tickTimer?.cancel();
    _persistProgress();
    _flushTime();
    _volumeSub?.cancel();
    VolumeController.instance.removeListener();
    VolumeController.instance.showSystemUI = true;
    WakelockPlus.disable();
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _scroll?.dispose();
    _chapter.dispose();
    _page.dispose();
    _pageCount.dispose();
    _progress.dispose();
    _chrome.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _active = true;
      _syncWakelock(ref.read(settingsProvider).readerKeepAwake);
      return;
    }
    _active = false;
    _persistProgress();
    _flushTime();
  }

  Future<void> _syncWakelock(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // A device without the wake lock plugin keeps the normal screen timeout.
    }
  }

  void _syncVolume(bool enabled) {
    if (enabled == _volumeEnabled) return;
    _volumeEnabled = enabled;
    if (!enabled) {
      _volumeSub?.cancel();
      _volumeSub = null;
      VolumeController.instance.showSystemUI = true;
      return;
    }
    VolumeController.instance.showSystemUI = false;
    _volumeSub = VolumeController.instance.addListener((double level) {
      final double delta = level - _volumeLevel;
      _volumeLevel = level;
      if (delta.abs() < 0.001) return;
      _bumpActivity();
      if (ref.read(settingsProvider).readerMode == ReaderMode.paged) {
        if (delta > 0) {
          _pagedKey.currentState?.previous();
        } else {
          _pagedKey.currentState?.next();
        }
      } else {
        final ScrollController? scroll = _scroll;
        final double step = MediaQuery.sizeOf(context).height * 0.85;
        if (scroll != null && scroll.hasClients) {
          final double target = (scroll.offset - (delta > 0 ? step : -step))
              .clamp(
                scroll.position.minScrollExtent,
                scroll.position.maxScrollExtent,
              );
          scroll.jumpTo(target);
        }
      }
      VolumeController.instance
          .setVolume(_volumeLevel)
          .catchError((Object _) {});
    });
  }

  void _tick() {
    if (!_active) return;
    if (DateTime.now().difference(_lastActivity) >
        const Duration(seconds: 90)) {
      return;
    }
    _pendingSeconds++;
    if (_pendingSeconds >= 60) _flushTime();
  }

  void _flushTime() {
    if (_pendingSeconds <= 0) return;
    ref.read(readingTimeProvider.notifier).add(_pendingSeconds);
    _pendingSeconds = 0;
  }

  void _bumpActivity() {
    _lastActivity = DateTime.now();
    _hideTimer?.cancel();
    final AppSettings settings = ref.read(settingsProvider);
    if (settings.readerAutoHide && _chrome.value > 0.5) {
      _hideTimer = Timer(settings.readerHideDelay.duration, _hideChrome);
    }
  }

  void _showChrome() {
    _chrome.forward();
    _bumpActivity();
  }

  void _hideChrome() {
    _hideTimer?.cancel();
    _chrome.reverse();
  }

  void _toggleChrome() {
    if (_chrome.value > 0.5) {
      _hideChrome();
    } else {
      _showChrome();
    }
  }

  void _onPosition(double chapter, int page, int pageCount, double progress) {
    if (_chapter.value == chapter &&
        _page.value == page &&
        (_progress.value - progress).abs() < 0.004) {
      return;
    }
    _chapter.value = chapter;
    _page.value = page;
    _pageCount.value = pageCount;
    _progress.value = progress;
    _lastActivity = DateTime.now();
    ref
        .read(readerControllerProvider(_args).notifier)
        .reportPosition(
          chapter: chapter,
          page: page,
          pageCount: pageCount,
          progress: progress,
        );
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 900), _persistProgress);
  }

  void _persistProgress() {
    final double chapter = _chapter.value;
    if (chapter <= 0) return;
    ref
        .read(readerProgressProvider.notifier)
        .save(
          _workKey,
          ReaderProgress(
            chapter: chapter,
            page: _page.value,
            pageCount: _pageCount.value,
            progress: _progress.value,
            updatedAt: DateTime.now(),
          ),
        );
  }

  ReaderOffsets _offsets(ReaderState state, ReaderMetrics metrics) {
    return ReaderOffsets(
      chapters: state.chapters,
      anchorChapter: state.anchorChapter,
      metrics: metrics,
      showDivider: ref.read(settingsProvider).readerShowDivider,
      knownHeights: _heights,
      aspects: ref.read(readerAspectCacheProvider),
    );
  }

  /// Builds the list at the saved page directly through the initial scroll
  /// offset, so the top of the chapter is never laid out or downloaded first.
  ScrollController _scrollFor(ReaderState state, ReaderMetrics metrics) {
    final ScrollController? existing = _scroll;
    if (existing != null) return existing;
    double initialOffset = 0;
    if (!_restored && _initialPage > 0) {
      final ReaderOffsets offsets = _offsets(state, metrics);
      final int count = state.chapter(state.anchorChapter)?.pages?.length ?? 0;
      if (count > 0) {
        final int page = _initialPage.clamp(0, count - 1);
        initialOffset = offsets.offsetOfPage(state.anchorChapter, page);
        if (initialOffset < 0) initialOffset = 0;
      }
    }
    final ScrollController controller = ScrollController(
      initialScrollOffset: initialOffset,
    );
    _scroll = controller;
    return controller;
  }

  void _restoreProgress(ReaderState state, ReaderMetrics metrics) {
    if (_restored) return;
    final ReaderChapter? anchor = state.chapter(state.anchorChapter);
    if (anchor == null || !anchor.isLoaded) return;
    if (_scroll == null && _initialPage > 0) {
      final int count = anchor.pages?.length ?? 0;
      double offset = 0;
      if (count > 0) {
        offset = _offsets(
          state,
          metrics,
        ).offsetOfPage(state.anchorChapter, _initialPage.clamp(0, count - 1));
      }
      _scroll = ScrollController(
        initialScrollOffset: offset < 0 ? 0 : offset,
      );
    }
    _restored = true;

    final int count = anchor.pages?.length ?? 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_chapter.value != state.anchorChapter) {
        _chapter.value = state.anchorChapter;
      }
      if (count > 0 && _pageCount.value == 0) {
        _pageCount.value = count;
        _page.value = _initialPage.clamp(0, count - 1);
        _progress.value = count == 0 ? 0 : (_page.value + 1) / count;
      }
    });
  }

  void _goChapter(ReaderState state, int delta) {
    final double current = _chapter.value;
    final double? target = delta > 0
        ? state.nextChapter(current)
        : state.previousChapter(current);
    if (target == null) return;

    AppHaptics.tap();
    _hideChrome();
    ref.read(readerControllerProvider(_args).notifier).ensure(target);

    final ReaderMetrics? metrics = _metrics;
    final ScrollController? scroll = _scroll;
    if (metrics == null || scroll == null || !scroll.hasClients) return;
    final double offset = _offsets(state, metrics).start(target);
    scroll.animateTo(
      offset.clamp(
        scroll.position.minScrollExtent,
        scroll.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _seek(ReaderState state, double value) {
    final ReaderMetrics? metrics = _metrics;
    if (metrics == null) return;
    if (ref.read(settingsProvider).readerMode == ReaderMode.paged) {
      _pagedKey.currentState?.jumpToFraction(value);
      return;
    }
    final ScrollController? scroll = _scroll;
    if (scroll == null || !scroll.hasClients) return;
    final ReaderOffsets offsets = _offsets(state, metrics);
    final double chapter = _chapter.value;
    final double target =
        offsets.start(chapter) + offsets.heightOfNumber(chapter) * value;
    scroll.jumpTo(
      target.clamp(
        scroll.position.minScrollExtent,
        scroll.position.maxScrollExtent,
      ),
    );
  }

  Future<void> _openChaptersSheet(ReaderState state) async {
    if (_sheetOpen) return;
    _hideChrome();
    _sheetOpen = true;
    await showReaderChaptersSheet(
      context: context,
      ref: ref,
      mangaId: widget.mangaId,
      chapters: state.chapterNumbers,
      current: _chapter.value,
      onSelected: (double number) {
        if (number == widget.chapterNumber) return;
        context.pushReplacement(
          AppRoutes.reader(
            widget.mangaId,
            number,
            source: _sourceId,
          ),
        );
      },
    );
    _sheetOpen = false;
  }

  Future<void> _openSettingsSheet() async {
    if (_sheetOpen) return;
    _hideChrome();
    _sheetOpen = true;
    await showReaderSettingsSheet(context: context, ref: ref);
    _sheetOpen = false;
  }

  void _backToDetails() {
    context.pushReplacement(
      AppRoutes.mangaDetail(widget.mangaId, source: _sourceId),
    );
  }

  void _retry() {
    ref.invalidate(readerControllerProvider(_args));
    final ScrollController? old = _scroll;
    _scroll = null;
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    setState(() {
      _restored = false;
      _heights.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ReaderState state = ref.watch(readerControllerProvider(_args));
    final AppSettings settings = ref.watch(settingsProvider);
    final ReaderPalette palette = ReaderPalette.of(settings.readerBackground);
    final Size size = MediaQuery.sizeOf(context);
    final ReaderMetrics metrics = ReaderMetrics(
      size: size,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
      fit: settings.readerFit,
    );
    _metrics = metrics;

    ref.listen<AppSettings>(settingsProvider, (
      AppSettings? previous,
      AppSettings next,
    ) {
      if (previous?.readerKeepAwake != next.readerKeepAwake) {
        _syncWakelock(next.readerKeepAwake);
      }
      if (previous?.readerVolumeKeys != next.readerVolumeKeys) {
        _syncVolume(next.readerVolumeKeys);
      }
    });

    _restoreProgress(state, metrics);

    final ReaderChapter? anchorChapter = state.chapter(state.anchorChapter);
    final MangaDetails? details = ref
        .watch(mangaDetailsProvider(_workKey))
        .value;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        // The first back press hides the reader bars, the next one leaves.
        if (_chrome.value > 0.5) {
          _hideChrome();
          return;
        }
        _persistProgress();
        context.pop();
      },
      child: Scaffold(
        backgroundColor: palette.background,
        body: NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification notification) {
            if (notification is ScrollStartNotification &&
                notification.dragDetails != null) {
              _hideChrome();
            }
            return false;
          },
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleChrome,
                  child: _body(
                    state: state,
                    settings: settings,
                    palette: palette,
                    metrics: metrics,
                    anchorChapter: anchorChapter,
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _chromeSlot(
                  top: true,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSizes.md,
                        AppSizes.sm,
                        AppSizes.md,
                        0,
                      ),
                      child: ValueListenableBuilder<double>(
                        valueListenable: _chapter,
                        builder:
                            (BuildContext context, double chapter, Widget? _) {
                              return ReaderTopBar(
                                mangaId: widget.mangaId,
                                sourceId: _sourceId,
                                title: details?.title ?? '',
                                coverUrl: details?.coverUrl ?? '',
                                chapter: chapter,
                                onBack: () {
                                  _persistProgress();
                                  context.pop();
                                },
                                onSettings: _openSettingsSheet,
                              );
                            },
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _chromeSlot(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSizes.md,
                      0,
                      AppSizes.md,
                      AppSizes.md,
                    ),
                    child: ValueListenableBuilder<double>(
                      valueListenable: _chapter,
                      builder:
                          (BuildContext context, double chapter, Widget? _) {
                            return ReaderBottomBar(
                              progress: _progress,
                              page: _page,
                              pageCount: _pageCount,
                              onSeek: (double value) => _seek(state, value),
                              onSeekStart: () => _hideTimer?.cancel(),
                              onSeekEnd: _bumpActivity,
                              onPrevious: () => _goChapter(state, -1),
                              onNext: () => _goChapter(state, 1),
                              onChapters: () => _openChaptersSheet(state),
                              onToggleMode: _toggleMode,
                              previousEnabled:
                                  state.previousChapter(chapter) != null,
                              nextEnabled: state.nextChapter(chapter) != null,
                            );
                          },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleMode() {
    final ReaderMode mode = ref.read(settingsProvider).readerMode;
    ref
        .read(settingsProvider.notifier)
        .setReaderMode(
          mode == ReaderMode.continuous
              ? ReaderMode.paged
              : ReaderMode.continuous,
        );
    AppHaptics.tap();
    _bumpActivity();
  }

  Widget _body({
    required ReaderState state,
    required AppSettings settings,
    required ReaderPalette palette,
    required ReaderMetrics metrics,
    required ReaderChapter? anchorChapter,
  }) {
    if (state.failed) {
      return ColoredBox(
        color: palette.background,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.xxl),
              child: AppStateView(
                icon: PhosphorIconsRegular.warningCircle,
                title: context.l10n.readerErrorTitle,
                description: context.l10n.readerErrorDescription,
                onRetry: _retry,
              ),
            ),
          ),
        ),
      );
    }

    if (!state.ready || anchorChapter == null || !anchorChapter.isLoaded) {
      return Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: palette.foreground,
          ),
        ),
      );
    }

    if (settings.readerMode == ReaderMode.paged) {
      return ReaderPagedView(
        key: _pagedKey,
        state: state,
        metrics: metrics,
        palette: palette,
        direction: settings.readerDirection,
        initialChapter: _chapter.value,
        initialPage: _page.value > 0 ? _page.value : _initialPage,
        onPosition: _onPosition,
        onRetry: (double number) =>
            ref.read(readerControllerProvider(_args).notifier).retry(number),
        onBackToDetails: _backToDetails,
      );
    }

    return ReaderPagesView(
      state: state,
      metrics: metrics,
      palette: palette,
      scrollController: _scrollFor(state, metrics),
      centerKey: _centerKey,
      knownHeights: _heights,
      showDivider: settings.readerShowDivider,
      zoomed: _zoomed,
      onPosition: _onPosition,
      onHeight: (double number, double height) {
        _heights[number] = height;
      },
      onRetry: (double number) =>
          ref.read(readerControllerProvider(_args).notifier).retry(number),
      onBackToDetails: _backToDetails,
      onZoomChanged: (bool zoomed) {
        if (zoomed == _zoomed) return;
        setState(() => _zoomed = zoomed);
      },
    );
  }

  Widget _chromeSlot({required bool top, required Widget child}) {
    return AnimatedBuilder(
      animation: _chromeCurve,
      child: child,
      builder: (BuildContext context, Widget? built) {
        final double value = _chromeCurve.value;
        return IgnorePointer(
          ignoring: value <= 0.02,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: FractionalTranslation(
              translation: Offset(0, (top ? -0.25 : 0.25) * (1 - value)),
              child: built,
            ),
          ),
        );
      },
    );
  }
}
