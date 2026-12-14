import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/hero_tags.dart';
import '../../../../core/utils/relative_time.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/manga.dart';

class LatestChapterCard extends StatelessWidget {
  const LatestChapterCard({required this.manga, required this.onTap, super.key});

  final Manga manga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int devicePixelRatio =
        MediaQuery.devicePixelRatioOf(context).round().clamp(1, 3);

    return Material(
      color: scheme.surfaceContainerHigh.withValues(
        alpha: scheme.brightness == Brightness.dark ? 0.5 : 0.7,
      ),
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: AppSizes.latestCardCoverWidth,
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: Hero(
                    tag: mangaCoverHeroTag(manga.id),
                    child: Material(
                      type: MaterialType.transparency,
                      child: AppNetworkImage(
                        url: manga.coverUrl,
                        borderRadius: AppSizes.latestCardCoverRadius,
                        memCacheWidth:
                            (AppSizes.latestCardCoverWidth * devicePixelRatio)
                                .round(),
                      ),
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
                    const SizedBox(height: AppSizes.md),
                    Row(
                      children: <Widget>[
                        _Badge(
                          label: AppStrings.chapterNumber(manga.latestChapter),
                        ),
                        if (manga.isFresh) ...<Widget>[
                          const SizedBox(width: AppSizes.sm),
                          const _Badge(label: AppStrings.newBadge),
                        ],
                        const Spacer(),
                        Icon(
                          PhosphorIconsRegular.clock,
                          size: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSizes.xs),
                        Flexible(
                          child: Text(
                            formatRelativeTime(manga.updatedAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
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
