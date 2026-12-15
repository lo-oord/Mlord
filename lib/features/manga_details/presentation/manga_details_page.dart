import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/domain/source_ref.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/size_format.dart';
import '../../../core/utils/share_actions.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../downloads/application/downloads_providers.dart';
import '../../downloads/data/download_manager.dart';
import '../../downloads/domain/download_models.dart';
import '../../downloads/presentation/widgets/download_options_popup.dart';
import '../../downloads/presentation/widgets/download_permissions_sheet.dart';
import '../../downloads/presentation/widgets/downloaded_storage_card.dart';
import '../../library/application/reading_providers.dart';
import '../../sources/application/sources_providers.dart';
import '../application/manga_details_providers.dart';
import '../domain/manga_chapter.dart';
import '../domain/manga_details.dart';
import 'widgets/chapter_selection_bar.dart';
import 'widgets/chapter_tile.dart';
import 'widgets/chapters_header.dart';
import 'widgets/circle_icon_button.dart';
import 'widgets/details_about.dart';
import 'widgets/details_actions.dart';
import 'widgets/details_header.dart';
import 'widgets/details_info_card.dart';
import 'widgets/manga_details_skeleton.dart';

class MangaDetailsPage extends ConsumerStatefulWidget {
  const MangaDetailsPage({
    required this.mangaId,
    this.sourceId = '',
    super.key,
  });

  final String mangaId;

  /// The source that owns this work, read from the route.
  final String sourceId;

  @override
  ConsumerState<MangaDetailsPage> createState() => _MangaDetailsPageState();
}

class _MangaDetailsPageState extends ConsumerState<MangaDetailsPage> {
  static const double _collapseOffset = 240;

  final ScrollController _controller = ScrollController();
  bool _collapsed = false;
  bool _descending = true;
  bool _timedOut = false;

  /// Selected chapter numbers, not positions, so sorting never breaks them.
  final Set<double> _selected = <double>{};
  final GlobalKey _chaptersKey = GlobalKey();
  double? _rangeAnchor;

  /// True when the page shows only the chapters saved on this device.
  bool _downloadedMode = false;
  bool _modeResolved = false;
  late String _sourceId = widget.sourceId;
  bool _downloading = false;
  bool _permissionHintShown = false;

  bool get _selecting => _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_modeResolved) return;
    _modeResolved = true;
    final Uri uri = GoRouterState.of(context).uri;
    _downloadedMode = uri.queryParameters['downloaded'] == '1';
    if (_sourceId.isEmpty) {
      _sourceId = uri.queryParameters['source'] ?? '';
    }
    if (_sourceId.isEmpty) {
      _sourceId = ref.read(activeSourceProvider)?.info.id ?? '';
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final bool collapsed = _controller.offset > _collapseOffset;
    if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
  }

  void _onTimeout() {
    if (!mounted || _timedOut) return;
    setState(() => _timedOut = true);
  }

  void _retry() {
    setState(() => _timedOut = false);
    if (_downloadedMode) {
      ref.invalidate(downloadedDetailsProvider(_workKey));
    } else {
      ref.invalidate(mangaDetailsProvider(_workKey));
    }
  }

  String get _workKey => mangaKey(_sourceId, widget.mangaId);

  void _openChapter(MangaDetails details, double chapterNumber) {
    ref
        .read(readChaptersProvider.notifier)
        .markRead(details.id, chapterNumber, sourceId: _sourceId);
    context.push(
      AppRoutes.reader(details.id, chapterNumber, source: _sourceId),
    );
  }

  void _startReading(MangaDetails details) {
    final Set<double> read = ref.read(
      readChaptersForProvider(_workKey),
    );
    final List<double> ascending =
        details.chapters.map((MangaChapter chapter) => chapter.number).toList()
          ..sort();
    if (ascending.isEmpty) return;
    final double lastRead = read.isEmpty
        ? -1
        : read.reduce((double a, double b) => a > b ? a : b);
    final double target = ascending.firstWhere(
      (double number) => number > lastRead,
      orElse: () => ascending.last,
    );
    _openChapter(details, target);
  }

  void _clearSelection() {
    if (_selected.isEmpty) return;
    AppHaptics.tap();
    setState(() {
      _selected.clear();
      _rangeAnchor = null;
    });
  }

  void _onChapterTap(MangaDetails details, MangaChapter chapter) {
    if (!_selecting) {
      _openChapter(details, chapter.number);
      return;
    }
    AppHaptics.tap();
    setState(() {
      if (!_selected.remove(chapter.number)) {
        _selected.add(chapter.number);
        _rangeAnchor = chapter.number;
      }
      if (_selected.isEmpty) _rangeAnchor = null;
    });
  }

  void _onChapterLongPress(MangaDetails details, MangaChapter chapter) {
    AppHaptics.medium();
    if (!_selecting) {
      setState(() {
        _selected.add(chapter.number);
        _rangeAnchor = chapter.number;
      });
      return;
    }

    final double anchor = _rangeAnchor ?? chapter.number;
    final double low = math.min(anchor, chapter.number);
    final double high = math.max(anchor, chapter.number);
    setState(() {
      _selected.addAll(<double>{
        for (final MangaChapter item in details.chapters)
          if (item.number >= low && item.number <= high) item.number,
      });
      _rangeAnchor = chapter.number;
    });
  }

  void _toggleSelectAll(MangaDetails details) {
    final Set<double> all = <double>{
      for (final MangaChapter chapter in details.chapters) chapter.number,
    };
    setState(() {
      if (_selected.length >= all.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(all);
      }
      _rangeAnchor = null;
    });
  }

  void _toggleRead(MangaDetails details) {
    final Set<double> before =
        ref.read(readChaptersProvider)[_workKey] ?? const <double>{};
    final Set<double> targets = <double>{..._selected};
    final bool allRead = targets.every(before.contains);
    final Set<double> after = <double>{...before};
    if (allRead) {
      after.removeAll(targets);
    } else {
      after.addAll(targets);
    }
    _commit(
      details: details,
      before: before,
      after: after,
      read: !allRead,
      count: targets.length,
    );
  }

  void _markReadUpTo(MangaDetails details) {
    final double limit = _selected.reduce(math.max);
    final Set<double> before =
        ref.read(readChaptersProvider)[_workKey] ?? const <double>{};
    final Set<double> after = <double>{...before};
    int added = 0;
    for (final MangaChapter chapter in details.chapters) {
      if (chapter.number <= limit && after.add(chapter.number)) added++;
    }
    _commit(
      details: details,
      before: before,
      after: after,
      read: true,
      count: added,
    );
  }

  void _commit({
    required MangaDetails details,
    required Set<double> before,
    required Set<double> after,
    required bool read,
    required int count,
  }) {
    ref.read(readChaptersProvider.notifier).setChapters(_workKey, after);
    _clearSelection();
    if (count <= 0) return;
    AppToast.info(
      context,
      read
          ? context.l10n.detailsMarkedRead(count)
          : context.l10n.detailsMarkedUnread(count),
      actionLabel: context.l10n.undo,
      onAction: () {
        ref.read(readChaptersProvider.notifier).setChapters(_workKey, before);
      },
    );
  }

  Future<void> _downloadChapters(
    MangaDetails details,
    List<MangaChapter> chapters,
  ) async {
    // Saved mode is offline: no download action starts from here.
    if (_downloadedMode) return;
    if (chapters.isEmpty || _downloading) return;
    _downloading = true;
    final String work = _workKey;
    final List<(String, double)> keys = <(String, double)>[
      for (final MangaChapter chapter in chapters) (work, chapter.number),
    ];
    final ChapterDownloadOverrides overrides = ref.read(
      chapterDownloadOverridesProvider.notifier,
    );
    // Optimistic state first, before any network or database work.
    for (final (String, double) key in keys) {
      overrides.markQueued(key);
    }
    try {
      if (!mounted) return;
      final AppLocalizations l10n = context.l10n;
      // The sheet never blocks the download; it is shown over the progress.
      unawaited(DownloadPermissionsSheet.show(context));
      final EnqueueOutcome outcome = await ref
          .read(downloadManagerProvider)
          .enqueue(
            details: details,
            chapters: chapters,
            labels: downloadLabelsOf(l10n),
            sourceId: _sourceId,
          );
      final Set<double> failedNumbers = outcome.failedChapters.isNotEmpty
          ? outcome.failedChapters
          : (outcome.failed > 0 && outcome.added == 0
                ? <double>{
                    for (final MangaChapter chapter in chapters) chapter.number,
                  }
                : const <double>{});
      for (final double number in failedNumbers) {
        overrides.markFailed((work, number));
      }
      if (outcome.added == 0 && !outcome.noSpace) {
        overrides.removeWhere(
          ((String, double) key) =>
              keys.contains(key) && !failedNumbers.contains(key.$2),
        );
      }
      if (outcome.noSpace) {
        for (final (String, double) key in keys) {
          overrides.markFailed(key);
        }
      }
      if (!mounted) return;
      if (outcome.noSpace) {
        AppToast.warning(context, l10n.downloadsNoSpace);
      } else if (outcome.busy) {
        AppToast.info(context, l10n.downloadsBusy);
      } else if (outcome.added > 0) {
        AppToast.success(
          context,
          l10n.downloadsStart,
          actionLabel: l10n.downloadsView,
          onAction: () => context.push(AppRoutes.downloads),
        );
      } else if (outcome.skipped > 0) {
        AppToast.info(context, l10n.downloadsExcluded('${outcome.skipped}'));
      } else if (outcome.failed > 0) {
        AppToast.warning(
          context,
          l10n.downloadsFailedReason(
            outcome.error ?? l10n.downloadsFailedSome,
          ),
        );
      }
      if (outcome.added > 0 && outcome.skipped > 0) {
        AppToast.info(context, l10n.downloadsExcluded('${outcome.skipped}'));
      }
      if (outcome.added > 0 && outcome.failed > 0) {
        AppToast.warning(
          context,
          l10n.downloadsFailedReason(
            outcome.error ?? l10n.downloadsFailedSome,
          ),
        );
      }
      if (!_permissionHintShown) {
        final bool canNotify = await ref
            .read(downloadNotificationsProvider)
            .canNotify();
        if (!canNotify && mounted) {
          _permissionHintShown = true;
          AppToast.info(context, l10n.downloadsPermissionAlertHint);
        }
      }
    } on Object catch (error) {
      for (final (String, double) key in keys) {
        overrides.markFailed(key);
      }
      if (mounted) {
        AppToast.warning(
          context,
          context.l10n.downloadsFailedReason('$error'),
        );
      }
    } finally {
      _downloading = false;
    }
  }

  Future<void> _openDownloadOptions(
    MangaDetails details,
    Set<double> saved,
    Set<double> read,
    Set<double> busy, {
    Rect? anchor,
  }) async {
    if (_downloadedMode) return;
    final Rect rect;
    if (anchor != null) {
      rect = anchor;
    } else {
      final RenderBox? box =
          _chaptersKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) return;
      final Rect boxRect = box.localToGlobal(Offset.zero) & box.size;
      rect = Rect.fromLTWH(boxRect.right - 48, boxRect.top, 48, boxRect.height);
    }
    await showDownloadOptions(
      context: context,
      anchor: rect,
      chapters: details.chapters,
      saved: saved,
      read: read,
      busy: busy,
      onStart: (List<MangaChapter> picked) =>
          _downloadChapters(details, picked),
    );
  }

  Future<void> _confirmDeleteChapter(
    MangaDetails details,
    double number,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.downloadsDeleteChapterTitle),
        content: Text(l10n.downloadsDeleteChapterMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ref.read(chapterDownloadOverridesProvider.notifier).remove((_workKey, number));
    await ref
        .read(downloadManagerProvider)
        .deleteChapter(_workKey, number);
    if (!mounted) return;
    AppToast.success(context, l10n.downloadsDeleted);
  }

  Future<void> _deleteSelected(MangaDetails details) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.downloadsDeleteChapterTitle),
        content: Text(l10n.downloadsDeleteChapterMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final Set<double> targets = <double>{..._selected};
    final ChapterDownloadOverrides overrides = ref.read(
      chapterDownloadOverridesProvider.notifier,
    );
    for (final double number in targets) {
      overrides.remove((_workKey, number));
      await ref
          .read(downloadManagerProvider)
          .deleteChapter(_workKey, number);
    }
    if (!mounted) return;
    _clearSelection();
    AppToast.success(context, l10n.downloadsDeleted);
  }

  Future<void> _deleteAll(MangaDetails details) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.downloadsDeleteMangaTitle),
        content: Text(l10n.downloadsDeleteMangaMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(downloadManagerProvider).deleteManga(_workKey);
    if (!mounted) return;
    AppToast.success(context, l10n.downloadsDeleted);
    context.pop();
  }

  double _headerHeight(BuildContext context) {
    final double height = MediaQuery.sizeOf(context).height * 0.56;
    return height.clamp(430, 560).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<MangaDetails?> asyncDetails = _downloadedMode
        ? ref.watch(downloadedDetailsProvider(_workKey))
        : ref.watch(mangaDetailsProvider(_workKey));
    final double headerHeight = _headerHeight(context);

    if (asyncDetails.hasValue && _timedOut) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _timedOut = false);
      });
    }

    final Widget body;
    if (_timedOut) {
      body = _DetailsError(
        key: const ValueKey<String>('details-error'),
        onRetry: _retry,
      );
    } else {
      body = asyncDetails.when(
        loading: () => KeyedSubtree(
          key: const ValueKey<String>('details-loading'),
          child: _buildLoading(context, headerHeight),
        ),
        error: (Object error, StackTrace stack) => _DetailsError(
          key: const ValueKey<String>('details-error'),
          onRetry: _retry,
        ),
        data: (MangaDetails? details) => details == null
            ? _DetailsError(
                key: const ValueKey<String>('details-error'),
                onRetry: _retry,
              )
            : KeyedSubtree(
                key: const ValueKey<String>('details-data'),
                child: _buildContent(context, details, headerHeight),
              ),
      );
    }

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && _selecting) _clearSelection();
      },
      child: Scaffold(body: SkeletonFade(child: body)),
    );
  }

  Widget _buildLoading(BuildContext context, double headerHeight) {
    return Stack(
      children: <Widget>[
        LoadingTimeout(
          onTimeout: _onTimeout,
          child: MangaDetailsSkeleton(headerHeight: headerHeight),
        ),
        PositionedDirectional(
          start: AppSizes.lg,
          top: AppSizes.sm,
          child: SafeArea(
            bottom: false,
            child: CircleIconButton(
              icon: PhosphorIconsRegular.arrowRight,
              semanticLabel: context.l10n.detailsBack,
              dark: true,
              size: 44,
              onPressed: () => context.pop(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    MangaDetails details,
    double headerHeight,
  ) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<MangaChapter> chapters = <MangaChapter>[...details.chapters]
      ..sort(
        (MangaChapter a, MangaChapter b) => _descending
            ? b.number.compareTo(a.number)
            : a.number.compareTo(b.number),
      );
    final Set<double> read = ref.watch(
      readChaptersForProvider(_workKey),
    );
    final Set<double> saved =
        ref.watch(downloadedChaptersProvider(_workKey)).value ??
        const <double>{};
    final Set<double> busy =
        ref.watch(downloadingChaptersProvider(_workKey)).value ??
        const <double>{};
    final DownloadJob? job = ref.watch(jobForMangaProvider(_workKey));
    final int chapterCount = details.chapters.length;
    final bool allSelected = _selecting && _selected.length >= chapterCount;
    final bool allRead = _selecting && _selected.every(read.contains);

    return Stack(
      children: <Widget>[
        CustomScrollView(
          controller: _controller,
          physics: const ClampingScrollPhysics(),
          slivers: <Widget>[
            SliverAppBar(
              pinned: true,
              expandedHeight: headerHeight,
              automaticallyImplyLeading: false,
              elevation: 0,
              scrolledUnderElevation: 0,
              backgroundColor: scheme.surfaceContainerLowest.withValues(
                alpha: 0.92,
              ),
              surfaceTintColor: Colors.transparent,
              leadingWidth: 68,
              leading: Center(
                child: CircleIconButton(
                  icon: _selecting
                      ? PhosphorIconsRegular.x
                      : PhosphorIconsRegular.arrowRight,
                  semanticLabel: _selecting
                      ? context.l10n.detailsCloseSelection
                      : context.l10n.detailsBack,
                  dark: true,
                  size: 44,
                  onPressed: _selecting ? _clearSelection : () => context.pop(),
                ),
              ),
              actions: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSizes.lg),
                  child: Center(
                    child: _selecting
                        ? IconButton(
                            onPressed: () => _toggleSelectAll(details),
                            tooltip: context.l10n.detailsSelectAll,
                            icon: Icon(
                              allSelected
                                  ? PhosphorIconsRegular.square
                                  : PhosphorIconsRegular.checkSquare,
                              size: 22,
                              color: scheme.onSurface,
                            ),
                          )
                        : CircleIconButton(
                            icon: PhosphorIconsRegular.shareNetwork,
                            semanticLabel: context.l10n.detailsShare,
                            dark: true,
                            size: 44,
                            onPressed: () => shareWork(
                              context,
                              title: details.title,
                            ),
                          ),
                  ),
                ),
              ],
              titleSpacing: 0,
              title: _selecting
                  ? Text(
                      context.l10n.detailsSelectedCount(_selected.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(
                        fontSize: 16,
                        color: scheme.onSurface,
                      ),
                    )
                  : AnimatedOpacity(
                      opacity: _collapsed ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Text(
                        details.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(
                          fontSize: 16,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: DetailsHeader(
                  details: details,
                  sourceId: _sourceId,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSizes.xxl),
                child: DetailsActions(
                  details: details,
                  sourceId: _sourceId,
                  job: job,
                  downloadEnabled: !_downloadedMode,
                  disabledReason: context.l10n.downloadsOfflineUnavailable,
                  onRead: () => _startReading(details),
                  onDownload: (Rect anchor) => _openDownloadOptions(
                    details,
                    saved,
                    read,
                    busy,
                    anchor: anchor,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pageHorizontalPadding,
                  AppSizes.xl,
                  AppSizes.pageHorizontalPadding,
                  0,
                ),
                child: DetailsAbout(
                  genres: details.genres,
                  description: details.description,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pageHorizontalPadding,
                  AppSizes.lg,
                  AppSizes.pageHorizontalPadding,
                  0,
                ),
                child: DetailsInfoCard(
                  details: details,
                  sourceId: _sourceId,
                ),
              ),
            ),
            if (_downloadedMode)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pageHorizontalPadding,
                    AppSizes.lg,
                    AppSizes.pageHorizontalPadding,
                    0,
                  ),
                  child: DownloadedStorageCard(
                    mangaId: _workKey,
                    onDeleteAll: () => _deleteAll(details),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSizes.xxl),
                child: ChaptersHeader(
                  key: _chaptersKey,
                  count: chapterCount,
                  descending: _descending,
                  job: job,
                  downloadEnabled: !_downloadedMode,
                  disabledReason: context.l10n.downloadsOfflineUnavailable,
                  onToggleSort: () =>
                      setState(() => _descending = !_descending),
                  onDownloadOptions: () =>
                      _openDownloadOptions(details, saved, read, busy),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pageHorizontalPadding,
                AppSizes.sm,
                AppSizes.pageHorizontalPadding,
                0,
              ),
              sliver: SliverList.separated(
                itemCount: chapters.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(height: AppSizes.sm),
                itemBuilder: (BuildContext context, int index) {
                  final MangaChapter chapter = chapters[index];
                  final int size = _downloadedMode
                      ? ref
                                .watch(
                                  chapterBytesProvider((
                                    _workKey,
                                    chapter.number,
                                  )),
                                )
                                .value
                                ?.$2 ??
                            0
                      : 0;
                  return RepaintBoundary(
                    child: ChapterTile(
                      key: ValueKey<double>(chapter.number),
                      chapter: chapter,
                      coverUrl: details.coverUrl,
                      isRead: read.contains(chapter.number),
                      selectionMode: _selecting,
                      selected: _selected.contains(chapter.number),
                      sizeLabel: size > 0 ? formatBytes(context, size) : null,
                      workKey: _workKey,
                      downloadEnabled: !_downloadedMode,
                      disabledReason: context.l10n.downloadsOfflineUnavailable,
                      onTap: () => _onChapterTap(details, chapter),
                      onLongPress: () => _onChapterLongPress(details, chapter),
                      onDownload: () =>
                          _downloadChapters(details, <MangaChapter>[chapter]),
                      onRetry: () {
                        final (String, double) key = (
                          _workKey,
                          chapter.number,
                        );
                        final ChapterDownloadInfo info = ref.read(
                          chapterDownloadProvider(key),
                        );
                        if (info.jobId != null) {
                          ref
                              .read(chapterDownloadOverridesProvider.notifier)
                              .markQueued(key);
                          ref
                              .read(downloadManagerProvider)
                              .retryChapter(_workKey, chapter.number);
                        } else {
                          _downloadChapters(details, <MangaChapter>[chapter]);
                        }
                      },
                      onDelete: () =>
                          _confirmDeleteChapter(details, chapter.number),
                    ),
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSizes.pageBottomInset + AppSizes.lg),
            ),
          ],
        ),
        PositionedDirectional(
          start: AppSizes.lg,
          end: AppSizes.lg,
          bottom: MediaQuery.paddingOf(context).bottom + AppSizes.lg,
          child: Center(
            child: ChapterSelectionBar(
              visible: _selecting,
              allRead: allRead,
              job: job,
              downloadEnabled: !_downloadedMode,
              disabledReason: context.l10n.downloadsOfflineUnavailable,
              onToggleRead: () => _toggleRead(details),
              onMarkReadUpTo: () => _markReadUpTo(details),
              onDownload: () => _downloadChapters(
                details,
                chapters
                    .where(
                      (MangaChapter chapter) =>
                          _selected.contains(chapter.number),
                    )
                    .toList(growable: false),
              ),
              onDelete: _downloadedMode ? () => _deleteSelected(details) : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailsError extends StatelessWidget {
  const _DetailsError({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.xxl),
            child: AppStateView(
              icon: PhosphorIconsRegular.warningCircle,
              title: context.l10n.detailsErrorTitle,
              description: context.l10n.detailsErrorDescription,
              onRetry: onRetry,
            ),
          ),
        ),
      ),
    );
  }
}
