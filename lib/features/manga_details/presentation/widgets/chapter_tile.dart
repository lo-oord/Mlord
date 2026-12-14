import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:skeletonizer/skeletonizer.dart';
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
    this.onLongPress,
    this.selectionMode = false,
    this.selected = false,
    super.key,
  });

  final MangaChapter chapter;
  final bool isRead;
  final String coverUrl;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback? onLongPress;
  final bool selectionMode;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Opacity(
      opacity: isRead && !selected ? 0.55 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: selected
              ? Border.all(color: scheme.primary, width: 1)
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: selected
              ? scheme.primary.withValues(alpha: 0.10)
              : scheme.surfaceContainerHigh.withValues(
                  alpha: scheme.brightness == Brightness.dark ? 0.4 : 0.65,
                ),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.sm),
              child: Row(
                children: <Widget>[
                  if (selectionMode) ...<Widget>[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? scheme.primary : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? scheme.primary
                              : scheme.outlineVariant,
                          width: 1.5,
                        ),
                      ),
                      child: selected
                          ? Icon(
                              PhosphorIconsRegular.check,
                              size: 13,
                              color: scheme.onPrimary,
                            )
                          : null,
                    ),
                    const SizedBox(width: AppSizes.sm),
                  ],
                  Skeleton.leaf(
                    child: SizedBox(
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
                  if (!selectionMode)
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
      ),
    );
  }
}
EOF
echo done