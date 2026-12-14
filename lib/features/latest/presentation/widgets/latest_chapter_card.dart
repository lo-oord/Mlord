import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_haptics.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/hero_tags.dart';
import '../../../../core/utils/relative_time.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/status_badge.dart';

class LatestChapterCard extends StatefulWidget {
  const LatestChapterCard({
    required this.manga,
    required this.onTap,
    this.onLongPress,
    this.skeleton = false,
    super.key,
  });

  final Manga manga;
  final VoidCallback onTap;
  final Future<void> Function(Rect anchor)? onLongPress;

  /// Draws a plain cover box instead of a network image for skeleton screens.
  final bool skeleton;

  @override
  State<LatestChapterCard> createState() => _LatestChapterCardState();
}

class _LatestChapterCardState extends State<LatestChapterCard> {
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
    final Manga manga = widget.manga;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int devicePixelRatio = MediaQuery.devicePixelRatioOf(context)
        .round()
        .clamp(1, 3);

    final Widget cover = widget.skeleton
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(
                AppSizes.latestCardCoverRadius,
              ),
            ),
          )
        : AppNetworkImage(
            url: manga.coverUrl,
            borderRadius: AppSizes.latestCardCoverRadius,
            memCacheWidth: (AppSizes.latestCardCoverWidth * devicePixelRatio)
                .round(),
          );

    return AnimatedScale(
      scale: _highlighted ? 1.015 : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      child: GestureDetector(
        onLongPress: _handleLongPress,
        child: Material(
          color: scheme.surfaceContainerHigh.withValues(
            alpha: scheme.brightness == Brightness.dark
                ? (_highlighted ? 0.75 : 0.5)
                : (_highlighted ? 0.95 : 0.7),
          ),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: AppSizes.latestCardCoverWidth,
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: widget.skeleton
                          ? cover
                          : Hero(
                              tag: mangaCoverHeroTag(manga.id),
                              child: Material(
                                type: MaterialType.transparency,
                                child: cover,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          manga.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title.copyWith(
                            fontSize: 15,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (manga.genres.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            manga.genres.join(AppStrings.genresSeparator),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSizes.sm),
                        Wrap(
                          spacing: AppSizes.sm,
                          runSpacing: AppSizes.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            _Badge(
                              label: context.l10n.chapterNumber(
                                formatChapterNumber(manga.latestChapter),
                              ),
                            ),
                            if (manga.isFresh)
                              _Badge(label: context.l10n.newBadge),
                          ],
                        ),
                        const SizedBox(height: AppSizes.sm),
                        Wrap(
                          spacing: AppSizes.sm,
                          runSpacing: AppSizes.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (manga.status != null)
                              StatusBadge(status: manga.status!),
                            if (manga.updatedAt != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    PhosphorIconsRegular.clock,
                                    size: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: AppSizes.xs),
                                  Text(
                                    formatRelativeTime(
                                      context.l10n,
                                      manga.updatedAt!,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.label.copyWith(
                                      fontSize: 11.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: AppSizes.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Text(
        label,
        style: AppTextStyles.label.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.primary,
        ),
      ),
    );
  }
}
