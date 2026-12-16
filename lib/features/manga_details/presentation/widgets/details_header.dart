import 'dart:io';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/utils/format.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/storage/app_image_cache.dart';
import '../../../../core/storage/source_image_provider.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/hero_tags.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/manga_details.dart';

/// Blurred backdrop, cover and the main facts about the manga.
class DetailsHeader extends StatelessWidget {
  const DetailsHeader({
    required this.details,
    required this.sourceId,
    this.skeleton = false,
    super.key,
  });

  final MangaDetails details;
  final String sourceId;

  /// Draws plain boxes instead of network images for skeleton screens.
  final bool skeleton;

  Future<void> _copyTitle(BuildContext context, String text) async {
    if (text.isEmpty) return;
    await HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    AppToast.success(context, context.l10n.detailsTitleCopied);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color background = scheme.surfaceContainerLowest;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        RepaintBoundary(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: AppSizes.detailsBackdropBlur,
              sigmaY: AppSizes.detailsBackdropBlur,
            ),
            child: skeleton
                ? ColoredBox(color: scheme.surfaceContainerHigh)
                : details.backgroundUrl.startsWith('/')
                ? Image.file(
                    File(details.backgroundUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (
                      BuildContext context,
                      Object error,
                      StackTrace? stack,
                    ) => ColoredBox(color: scheme.surfaceContainerHigh),
                  )
                : isAvifUrl(details.backgroundUrl)
                ? Image(
                    image: NetworkAvifImage(details.backgroundUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (
                      BuildContext context,
                      Object error,
                      StackTrace? stack,
                    ) => ColoredBox(color: scheme.surfaceContainerHigh),
                  )
                : CachedNetworkImage(
                    imageUrl: details.backgroundUrl,
                    cacheKey: AppImageCache.keyFor(details.backgroundUrl),
                    cacheManager: AppImageCache.manager,
                    fit: BoxFit.cover,
                    memCacheWidth: (MediaQuery.sizeOf(context).width * 2)
                        .round(),
                    placeholder: (BuildContext context, String url) =>
                        ColoredBox(color: scheme.surfaceContainerHigh),
                    errorWidget: (
                      BuildContext context,
                      String url,
                      Object error,
                    ) => ColoredBox(color: scheme.surfaceContainerHigh),
                  ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                background.withValues(alpha: 0.35),
                background.withValues(alpha: 0.15),
                background.withValues(alpha: 0.8),
                background,
              ],
              stops: const <double>[0, 0.32, 0.78, 1],
            ),
          ),
        ),
        Positioned(
          left: AppSizes.pageHorizontalPadding,
          right: AppSizes.pageHorizontalPadding,
          bottom: AppSizes.lg,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Hero(
                tag: mangaCoverHeroTag(sourceId, details.id),
                child: Material(
                  type: MaterialType.transparency,
                  child: Container(
                    width: AppSizes.detailsCoverWidth,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        AppSizes.detailsCoverRadius,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 22,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: skeleton
                          ? DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.onSurface.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(
                                  AppSizes.detailsCoverRadius,
                                ),
                              ),
                            )
                          : AppNetworkImage(
                              url: details.coverUrl,
                              borderRadius: AppSizes.detailsCoverRadius,
                              showLibraryBadge: false,
                              memCacheWidth: (AppSizes.detailsCoverWidth * 3)
                                  .round(),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onLongPress: () => _copyTitle(context, details.title),
                      child: Text(
                        details.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headline.copyWith(
                          fontSize: 23,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (details.alternativeTitle.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSizes.xs),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onLongPress: () =>
                            _copyTitle(context, details.alternativeTitle),
                        child: Text(
                          details.alternativeTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                    if (details.releaseYear > 0 || details.rating > 0) ...[
                      const SizedBox(height: AppSizes.sm),
                      Row(
                        children: <Widget>[
                          if (details.releaseYear > 0)
                            Text(
                              '${details.releaseYear}',
                              style: AppTextStyles.label.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          if (details.releaseYear > 0 && details.rating > 0)
                            Text(
                              AppStrings.genresSeparator,
                              style: AppTextStyles.label.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          if (details.rating > 0) ...<Widget>[
                            const Icon(
                              PhosphorIconsFill.star,
                              size: 13,
                              color: AppColors.gold,
                            ),
                            const SizedBox(width: AppSizes.xs),
                            Text(
                              formatRating(details.rating),
                              style: AppTextStyles.label.copyWith(
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSizes.md),
                    StatusBadge(status: details.status),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
