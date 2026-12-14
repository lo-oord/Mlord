import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/relative_time.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/manga_chapter.dart';

class ChapterTile extends StatelessWidget {
  const ChapterTile({
    required this.chapter,
    required this.isRead,
    required this.coverUrl,
    required this.onTap,
    required this.onDownload,
    super.key,
  });

  final MangaChapter chapter;
  final bool isRead;
  final String coverUrl;
  final VoidCallback onTap;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Opacity(
      opacity: isRead ? 0.55 : 1,
      child: Material(
        color: scheme.surfaceContainerHigh.withValues(
          alpha: scheme.brightness == Brightness.dark ? 0.4 : 0.65,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.sm),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: AppSizes.chapterThumbWidth,
                  child: AspectRatio(
                    aspectRatio: 2 / 3,
                    child: AppNetworkImage(
                      url: chapter.thumbnailUrl ?? coverUrl,
                      borderRadius: AppSizes.chapterThumbRadius,
                      memCacheWidth: (AppSizes.chapterThumbWidth * 3).round(),
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              context.l10n.chapterNumber(chapter.number),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.title.copyWith(
                                fontSize: 15,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          if (isRead) ...<Widget>[
                            const SizedBox(width: AppSizes.xs),
                            Icon(
                              PhosphorIconsRegular.checkCircle,
                              size: 14,
                              color: scheme.primary,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSizes.xs),
                      Text(
                        formatRelativeTime(context.l10n, chapter.publishedAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label.copyWith(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onDownload,
                  tooltip: context.l10n.detailsDownloadChapter(chapter.number),
                  icon: Icon(
                    PhosphorIconsRegular.downloadSimple,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
