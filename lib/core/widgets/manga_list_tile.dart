import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import '../domain/manga.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';
import '../utils/app_haptics.dart';
import '../utils/hero_tags.dart';
import '../../features/library/presentation/widgets/library_badge.dart';
import '../domain/source_ref.dart';
import 'app_network_image.dart';
import 'rating_badge.dart';
import 'status_badge.dart';

/// Horizontal manga card shared by explore and library.
class MangaListTile extends StatefulWidget {
  const MangaListTile({
    required this.manga,
    required this.onTap,
    this.onLongPress,
    this.progress,
    this.lastReadChapter,
    this.enableHero = true,
    this.skeleton = false,
    this.badge,
    this.showLibraryBadge = true,
    super.key,
  });

  final Manga manga;
  final VoidCallback onTap;
  final Future<void> Function(Rect anchor)? onLongPress;
  final double? progress;
  final double? lastReadChapter;
  final bool enableHero;

  /// Draws a plain cover box instead of a network image for skeleton screens.
  final bool skeleton;

  /// Small label under the facts, e.g. the saved chapter count and size.
  final Widget? badge;

  /// Draws the library bookmark over the cover when the work is saved.
  final bool showLibraryBadge;

  @override
  State<MangaListTile> createState() => _MangaListTileState();
}

class _MangaListTileState extends State<MangaListTile> {
  bool _highlighted = false;

  Future<void> _handleLongPress() async {
    final Future<void> Function(Rect anchor)? handler = widget.onLongPress;
    if (handler == null) return;
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final Rect rect = box.localToGlobal(Offset.zero) & box.size;
    await AppHaptics.medium();
    if (!mounted) return;
    setState(() => _highlighted = true);
    try {
      await handler(rect);
    } finally {
      if (mounted) setState(() => _highlighted = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Manga manga = widget.manga;
    final int dpr = MediaQuery.devicePixelRatioOf(context).round().clamp(1, 3);

    return RepaintBoundary(
      child: AnimatedScale(
        scale: _highlighted ? 1.015 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.tileRadius),
            color: _highlighted
                ? scheme.onSurface.withValues(alpha: 0.05)
                : Colors.transparent,
          ),
          child: GestureDetector(
            onLongPress: _handleLongPress,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(AppSizes.tileRadius),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: AppSizes.tileCoverWidth,
                          child: AspectRatio(
                            aspectRatio: 2 / 3,
                            child: widget.skeleton
                                ? DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.07,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppSizes.tileCoverRadius,
                                      ),
                                    ),
                                  )
                                : Stack(
                                    fit: StackFit.expand,
                                    children: <Widget>[
                                      widget.enableHero
                                          ? Hero(
                                              tag: mangaCoverHeroTag(
                                                manga.sourceId,
                                                manga.id,
                                              ),
                                              child: Material(
                                                type: MaterialType.transparency,
                                                child: AppNetworkImage(
                                                  url: manga.coverUrl,
                                                  borderRadius:
                                                      AppSizes.tileCoverRadius,
                                                  memCacheWidth:
                                                      (AppSizes.tileCoverWidth *
                                                              dpr)
                                                          .round(),
                                                  showLibraryBadge: false,
                                                ),
                                              ),
                                            )
                                          : AppNetworkImage(
                                              url: manga.coverUrl,
                                              borderRadius:
                                                  AppSizes.tileCoverRadius,
                                              memCacheWidth:
                                                  (AppSizes.tileCoverWidth * dpr)
                                                      .round(),
                                              showLibraryBadge: false,
                                            ),
                                      if (widget.showLibraryBadge)
                                        Align(
                                          alignment:
                                              AlignmentDirectional.topEnd,
                                          child: Padding(
                                            padding: const EdgeInsets.all(
                                              AppSizes.xs,
                                            ),
                                            child: LibraryBadge(
                                              workKey: mangaKey(
                                                manga.sourceId,
                                                manga.id,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(width: AppSizes.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                manga.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.title.copyWith(
                                  fontSize: 15.5,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: AppSizes.xs + 2),
                              Text(
                                manga.releaseYear == null
                                    ? context.l10n.mangaWord
                                    : '${context.l10n.mangaWord}'
                                          '${AppStrings.genresSeparator}'
                                          '${manga.releaseYear}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.label.copyWith(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              if (manga.genres.isNotEmpty) ...<Widget>[
                                const SizedBox(height: AppSizes.xs),
                                Text(
                                  manga.genres.join(AppStrings.genresSeparator),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.label.copyWith(
                                    fontSize: 11.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSizes.md),
                              Row(
                                children: <Widget>[
                                  if (manga.status != null)
                                    Flexible(
                                      child: StatusBadge(status: manga.status!),
                                    ),
                                  if (manga.status != null && manga.rating > 0)
                                    const SizedBox(width: AppSizes.md),
                                  if (manga.rating > 0)
                                    RatingBadge(rating: manga.rating),
                                  if (manga.chapterCount > 0) ...<Widget>[
                                    const SizedBox(width: AppSizes.md),
                                    Flexible(
                                      child: Text(
                                        context.l10n.chaptersCount(
                                          manga.chapterCount,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.label.copyWith(
                                          fontSize: 11.5,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (widget.badge != null) ...<Widget>[
                      const SizedBox(height: AppSizes.sm),
                      widget.badge!,
                    ],
                    if (widget.progress != null) ...<Widget>[
                      const SizedBox(height: AppSizes.md),
                      Text(
                        context.l10n.libraryLastRead(
                          formatChapterNumber(
                            widget.lastReadChapter ?? manga.latestChapter,
                          ),
                        ),
                        style: AppTextStyles.label.copyWith(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusPill,
                        ),
                        child: LinearProgressIndicator(
                          value: widget.progress!.clamp(0, 1),
                          minHeight: 3,
                          backgroundColor: scheme.onSurface.withValues(
                            alpha: 0.08,
                          ),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            scheme.primary,
                          ),
                        ),
                      ),
                    ],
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
