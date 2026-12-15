import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../domain/manga_chapter.dart';
import '../../domain/manga_details.dart';
import 'chapter_tile.dart';
import 'chapters_header.dart';
import 'details_about.dart';
import 'details_actions.dart';
import 'details_header.dart';
import 'details_info_card.dart';

/// Details placeholder built from the real page widgets.
///
/// It lives inside the same [CustomScrollView] shape as the loaded page, so
/// the header, cover, buttons, chips, card and chapter list keep their exact
/// position and size. It never covers the screen and never takes input.
class MangaDetailsSkeleton extends StatelessWidget {
  const MangaDetailsSkeleton({required this.headerHeight, super.key});

  final double headerHeight;

  static MangaDetails get _details {
    final DateTime now = DateTime.now();
    final List<MangaChapter> chapters = List<MangaChapter>.generate(
      4,
      (int index) => MangaChapter(
        number: (12 - index).toDouble(),
        publishedAt: now.subtract(Duration(days: index * 4)),
      ),
    );
    return MangaDetails(
      id: 'skeleton-details',
      title: 'Loading manga title',
      alternativeTitle: 'Loading alternative title',
      coverUrl: '',
      backgroundUrl: '',
      rating: 8,
      releaseYear: 2024,
      status: MangaStatus.ongoing,
      genres: const <String>['Loading genre', 'Another genre'],
      description: 'Loading the description of this manga for the reader.',
      author: 'Loading author',
      artist: 'Loading artist',
      publisher: 'Loading publisher',
      chapters: chapters,
    );
  }

  static void _ignore() {}

  @override
  Widget build(BuildContext context) {
    final MangaDetails details = _details;

    return AppSkeleton(
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverAppBar(
            pinned: false,
            expandedHeight: headerHeight,
            automaticallyImplyLeading: false,
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: DetailsHeader(
                sourceId: '',
                details: details,
                skeleton: true,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSizes.xxl),
              child: DetailsActions(
                sourceId: '',
                details: details,
                onRead: _ignore,
                onDownload: (Rect _) {},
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
              child: DetailsInfoCard(details: details, sourceId: ''),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSizes.xxl),
              child: ChaptersHeader(
                count: details.chapters.length,
                descending: true,
                onToggleSort: _ignore,
                onDownloadOptions: _ignore,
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
              itemCount: details.chapters.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: AppSizes.sm),
              itemBuilder: (BuildContext context, int index) {
                return ChapterTile(
                  key: ValueKey<double>(details.chapters[index].number),
                  chapter: details.chapters[index],
                  coverUrl: '',
                  isRead: index.isOdd,
                  skeleton: true,
                  onTap: _ignore,
                  onDownload: _ignore,
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height:
                  MediaQuery.paddingOf(context).bottom +
                  AppSizes.pageBottomInset +
                  AppSizes.lg,
            ),
          ),
        ],
      ),
    );
  }
}
