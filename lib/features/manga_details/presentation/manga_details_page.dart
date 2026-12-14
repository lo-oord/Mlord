import 'package:flutter_animate/flutter_animate.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/l10n/l10n.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/snackbars.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../library/application/reading_providers.dart';
import '../application/manga_details_providers.dart';
import '../domain/manga_chapter.dart';
import '../../../core/widgets/app_toast.dart';
import '../domain/manga_details.dart';
import 'widgets/chapter_tile.dart';
import 'widgets/chapters_header.dart';
import 'widgets/circle_icon_button.dart';
import 'widgets/details_about.dart';
import 'widgets/details_actions.dart';
import 'widgets/details_header.dart';
import 'widgets/details_info_card.dart';

class MangaDetailsPage extends ConsumerStatefulWidget {
  const MangaDetailsPage({required this.mangaId, super.key});

  final String mangaId;

  @override
  ConsumerState<MangaDetailsPage> createState() => _MangaDetailsPageState();
}

class _MangaDetailsPageState extends ConsumerState<MangaDetailsPage> {
  static const double _collapseOffset = 240;

  final ScrollController _controller = ScrollController();
  bool _collapsed = false;
  bool _descending = true;
  bool _selectionMode = false;
  final Set<int> _selected = <int>{};
  int? _lastSelected;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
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

  void _enterSelection(int chapterNumber) {
    AppHaptics.medium();
    if (!mounted) return;
    setState(() {
      _selectionMode = true;
      _selected
        ..clear()
        ..add(chapterNumber);
      _lastSelected = chapterNumber;
    });
  }

  void _toggleSelection(int chapterNumber) {
    setState(() {
      if (_selected.contains(chapterNumber)) {
        _selected.remove(chapterNumber);
        if (_selected.isEmpty) {
          _selectionMode = false;
          _lastSelected = null;
        }
      } else {
        _selected.add(chapterNumber);
        _lastSelected = chapterNumber;
      }
    });
  }

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selected.clear();
      _lastSelected = null;
    });
  }

  void _handleLongPress(MangaDetails details, int chapterNumber) {
    if (!_selectionMode) {
      _enterSelection(chapterNumber);
      return;
    }
    if (_lastSelected == null) {
      _toggleSelection(chapterNumber);
      return;
    }
    AppHaptics.medium();
    final int a = _lastSelected!;
    final int b = chapterNumber;
    final int min = a < b ? a : b;
    final int max = a < b ? b : a;
    setState(() {
      for (final MangaChapter chapter in details.chapters) {
        if (chapter.number >= min && chapter.number <= max) {
          _selected.add(chapter.number);
        }
      }
      _lastSelected = chapterNumber;
    });
  }

  Future<void> _markSelected(MangaDetails details, bool asRead) async {
    final Set<int> previous =
        ref.read(readChaptersForProvider(details.id));
    final int count = _selected.length;
    if (asRead) {
      ref.read(readChaptersProvider.notifier).markReadMany(details.id, _selected);
    } else {
      ref.read(readChaptersProvider.notifier).markUnreadMany(details.id, _selected);
    }
    final String message = asRead
        ? context.l10n.detailsMarkedRead(count)
        : context.l10n.detailsMarkedUnread(count);
    _exitSelection();
    AppToast.success(
      context,
      message,
      actionLabel: context.l10n.undo,
      onAction: () => ref
          .read(readChaptersProvider.notifier)
          .setReadSet(details.id, previous),
    );
  }

  Future<void> _markPreviousRead(MangaDetails details) async {
    if (_selected.isEmpty) return;
    final int target = _selected.reduce((int a, int b) => a > b ? a : b);
    final List<int> toMark = details.chapters
        .map((MangaChapter c) => c.number)
        .where((int n) => n <= target)
        .toList(growable: false);
    final Set<int> previous = ref.read(readChaptersForProvider(details.id));
    ref.read(readChaptersProvider.notifier).markReadMany(details.id, toMark);
    _exitSelection();
    AppToast.success(
      context,
      context.l10n.detailsMarkedRead(toMark.length),
      actionLabel: context.l10n.undo,
      onAction: () => ref
          .read(readChaptersProvider.notifier)
          .setReadSet(details.id, previous),
    );
  }

  void _openChapter(MangaDetails details, int chapterNumber) {
    ref
        .read(readChaptersProvider.notifier)
        .markRead(details.id, chapterNumber);
    context.push(AppRoutes.reader(details.id, chapterNumber));
  }

  void _startReading(MangaDetails details) {
    final Set<int> read = ref.read(readChaptersForProvider(details.id));
    final List<int> ascending = details.chapters
        .map((MangaChapter chapter) => chapter.number)
        .toList()
      ..sort();
    if (ascending.isEmpty) return;
    final int lastRead =
        read.isEmpty ? -1 : read.reduce((int a, int b) => a > b ? a : b);
    final int target = ascending.firstWhere(
      (int number) => number > lastRead,
      orElse: () => ascending.last,
    );
    _openChapter(details, target);
  }

  double _headerHeight(BuildContext context) {
    final double height = MediaQuery.sizeOf(context).height * 0.56;
    return height.clamp(430, 560).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<MangaDetails> asyncDetails =
        ref.watch(mangaDetailsProvider(widget.mangaId));
    final double headerHeight = _headerHeight(context);

    return PopScope(
      canPop: !_selectionMode,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && _selectionMode) _exitSelection();
      },
      child: Scaffold(
        body: asyncDetails.when(
        loading: () => SafeArea(
          bottom: false,
          child: Skeletonizer(
            enabled: true,
            enableSwitchAnimation: true,
            child: _buildContent(
              context,
              _detailsSkeletonData,
              headerHeight,
            ),
          ),
        ),
        error: (Object error, StackTrace stack) => _DetailsError(
          onRetry: () => ref.invalidate(mangaDetailsProvider(widget.mangaId)),
        ),
        data: (MangaDetails details) => Stack(
          children: <Widget>[
            _buildContent(context, details, headerHeight),
            _SelectionActionBar(
              selectionMode: _selectionMode,
              selectedCount: _selected.length,
              allRead: _selected.isNotEmpty &&
                  _selected.every(
                    ref.read(readChaptersForProvider(details.id)).contains,
                  ),
              onMarkRead: () => _markSelected(details, true),
              onMarkUnread: () => _markSelected(details, false),
              onMarkPrevious: () => _markPreviousRead(details),
              onDownload: () => showComingSoonSnackBar(context),
            ),
          ],
        ),
      ), // when
    ); // Scaffold
  ); // PopScope
  } // build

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
    final Set<int> read = ref.watch(readChaptersForProvider(details.id));

    return CustomScrollView(
      controller: _controller,
      physics: const BouncingScrollPhysics(),
      slivers: <Widget>[
        SliverAppBar(
          pinned: true,
          expandedHeight: headerHeight,
          automaticallyImplyLeading: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: scheme.surfaceContainerLowest.withValues(alpha: 0.92),
          surfaceTintColor: Colors.transparent,
          leadingWidth: 68,
          leading: Center(
            child: _selectionMode
                ? IconButton(
                    onPressed: _exitSelection,
                    icon: Icon(
                      PhosphorIconsRegular.x,
                      size: 22,
                      color: scheme.onSurface,
                    ),
                  )
                : CircleIconButton(
                    icon: PhosphorIconsRegular.arrowRight,
                    semanticLabel: context.l10n.detailsBack,
                    dark: true,
                    size: 44,
                    onPressed: () => context.pop(),
                  ),
          ),
          actions: <Widget>[
            if (_selectionMode)
              IconButton(
                onPressed: () {
                  setState(() {
                    _selected
                      ..clear()
                      ..addAll(
                        details.chapters.map((MangaChapter c) => c.number),
                      );
                  });
                },
                icon: Icon(
                  PhosphorIconsRegular.checks,
                  size: 22,
                  color: scheme.onSurface,
                ),
                tooltip: context.l10n.detailsSelectAll,
              )
            else
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSizes.lg),
                child: Center(
                  child: CircleIconButton(
                    icon: PhosphorIconsRegular.shareNetwork,
                    semanticLabel: context.l10n.detailsShare,
                    dark: true,
                    size: 44,
                    onPressed: () => showComingSoonSnackBar(context),
                  ),
                ),
              ),
          ],
          titleSpacing: 0,
          title: _selectionMode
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
            background: DetailsHeader(details: details),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSizes.xxl),
            child: DetailsActions(
              details: details,
              onRead: () => _startReading(details),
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
            child: DetailsInfoCard(details: details),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSizes.xxl),
            child: ChaptersHeader(
              count: details.chapters.length,
              descending: _descending,
              onToggleSort: () => setState(() => _descending = !_descending),
              onDownloadAll: () => showComingSoonSnackBar(context),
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
              return RepaintBoundary(
                child: ChapterTile(
                  chapter: chapter,
                  coverUrl: details.coverUrl,
                  isRead: read.contains(chapter.number),
                  selectionMode: _selectionMode,
                  selected: _selected.contains(chapter.number),
                  onTap: () {
                    if (_selectionMode) {
                      _toggleSelection(chapter.number);
                    } else {
                      _openChapter(details, chapter.number);
                    }
                  },
                  onLongPress: () => _handleLongPress(details, chapter.number),
                  onDownload: () => showComingSoonSnackBar(context),
                )
                    .animate(delay: (index.clamp(0, 8) * 45).ms)
                    .fadeIn(duration: 300.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: 0.06,
                      end: 0,
                      duration: 300.ms,
                      curve: Curves.easeOutCubic,
                    ),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppSizes.pageBottomInset + AppSizes.lg),
        ),
      ],
    );
  }
}

class _DetailsError extends StatelessWidget {
  const _DetailsError({required this.onRetry});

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

final MangaDetails _detailsSkeletonData = MangaDetails(
  id: 'details-skeleton',
  title: 'Loading manga title',
  alternativeTitle: 'Alternative title',
  coverUrl: '',
  backgroundUrl: '',
  rating: 4.5,
  releaseYear: 2024,
  status: MangaStatus.ongoing,
  genres: const <String>['Action', 'Drama', 'Fantasy'],
  description: 'Loading description text for the manga details page.',
  author: 'Author name',
  artist: 'Artist name',
  publisher: 'Publisher',
  chapters: List<MangaChapter>.generate(
    6,
    (int index) => MangaChapter(
      number: 12 - index,
      publishedAt: DateTime(2024),
      title: 'Chapter title',
    ),
  ),
);

class _SelectionActionBar extends StatelessWidget {
  const _SelectionActionBar({
    required this.selectionMode,
    required this.selectedCount,
    required this.allRead,
    required this.onMarkRead,
    required this.onMarkUnread,
    required this.onMarkPrevious,
    required this.onDownload,
  });

  final bool selectionMode;
  final int selectedCount;
  final bool allRead;
  final VoidCallback onMarkRead;
  final VoidCallback onMarkUnread;
  final VoidCallback onMarkPrevious;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MediaQueryData media = MediaQuery.of(context);

    return Positioned(
      left: AppSizes.lg,
      right: AppSizes.lg,
      bottom: media.padding.bottom +
          AppSizes.navBarVisualHeight +
          AppSizes.sm,
      child: IgnorePointer(
        ignoring: !selectionMode,
        child: AnimatedSlide(
          offset: selectionMode ? Offset.zero : const Offset(0, 1.2),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: selectionMode ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.sm,
                  vertical: AppSizes.xs,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    IconButton(
                      onPressed: selectedCount == 0
                          ? null
                          : (allRead ? onMarkUnread : onMarkRead),
                      tooltip: allRead
                          ? context.l10n.detailsMarkUnread
                          : context.l10n.detailsMarkRead,
                      icon: Icon(
                        allRead
                            ? PhosphorIconsRegular.eyeSlash
                            : PhosphorIconsRegular.checkCircle,
                        size: 20,
                        color: scheme.onSurface,
                      ),
                    ),
                    IconButton(
                      onPressed: selectedCount == 0 ? null : onMarkPrevious,
                      tooltip: context.l10n.detailsMarkPreviousRead,
                      icon: Icon(
                        PhosphorIconsRegular.arrowDown,
                        size: 20,
                        color: scheme.onSurface,
                      ),
                    ),
                    IconButton(
                      onPressed: selectedCount == 0 ? null : onDownload,
                      tooltip: context.l10n.detailsDownloadSelected,
                      icon: Icon(
                        PhosphorIconsRegular.downloadSimple,
                        size: 20,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
