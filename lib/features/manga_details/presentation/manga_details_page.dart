import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/snackbars.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../library/application/reading_providers.dart';
import '../application/manga_details_providers.dart';
import '../domain/manga_chapter.dart';
import '../domain/manga_details.dart';
import 'widgets/chapter_tile.dart';
import 'widgets/chapters_header.dart';
import 'widgets/circle_icon_button.dart';
import 'widgets/details_about.dart';
import 'widgets/details_actions.dart';
import 'widgets/details_header.dart';
import 'widgets/details_info_card.dart';
import 'widgets/manga_details_skeleton.dart';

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

    return Scaffold(
      body: asyncDetails.when(
        loading: () => SafeArea(
          bottom: false,
          child: Stack(
            children: <Widget>[
              MangaDetailsSkeleton(headerHeight: headerHeight),
              PositionedDirectional(
                start: AppSizes.lg,
                top: AppSizes.sm,
                child: CircleIconButton(
                  icon: PhosphorIconsRegular.arrowRight,
                  semanticLabel: AppStrings.detailsBack,
                  dark: true,
                  size: 44,
                  onPressed: () => context.pop(),
                ),
              ),
            ],
          ),
        ),
        error: (Object error, StackTrace stack) => _DetailsError(
          onRetry: () => ref.invalidate(mangaDetailsProvider(widget.mangaId)),
        ),
        data: (MangaDetails details) => _buildContent(
          context,
          details,
          headerHeight,
        ),
      ),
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
            child: CircleIconButton(
              icon: PhosphorIconsRegular.arrowRight,
              semanticLabel: AppStrings.detailsBack,
              dark: true,
              size: 44,
              onPressed: () => context.pop(),
            ),
          ),
          actions: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSizes.lg),
              child: Center(
                child: CircleIconButton(
                  icon: PhosphorIconsRegular.shareNetwork,
                  semanticLabel: AppStrings.detailsShare,
                  dark: true,
                  size: 44,
                  onPressed: () => showComingSoonSnackBar(context),
                ),
              ),
            ),
          ],
          titleSpacing: 0,
          title: AnimatedOpacity(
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
                  onTap: () => _openChapter(details, chapter.number),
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
              title: AppStrings.detailsErrorTitle,
              description: AppStrings.detailsErrorDescription,
              onRetry: onRetry,
            ),
          ),
        ),
      ),
    );
  }
}
