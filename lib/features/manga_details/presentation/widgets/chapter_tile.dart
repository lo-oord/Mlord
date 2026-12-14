import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/format.dart';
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
    this.skeleton = false,
    this.isDownloaded = false,
    this.downloadProgress,
    this.sizeLabel,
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

  /// Draws a plain thumbnail box instead of a network image.
  final bool skeleton;

  /// Shows the saved mark instead of the download button.
  final bool isDownloaded;

  /// 0..1 while this chapter is being downloaded, null when idle.
  final double? downloadProgress;

  /// Size of the saved chapter, shown under its number.
  final String? sizeLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color baseColor = scheme.surfaceContainerHigh.withValues(
      alpha: scheme.brightness == Brightness.dark ? 0.4 : 0.65,
    );

    return Opacity(
      opacity: isRead && !selectionMode ? 0.55 : 1,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(
                  scheme.primary.withValues(alpha: 0.12),
                  baseColor,
                )
              : baseColor,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(
            color: selected
                ? scheme.primary.withValues(alpha: 0.55)
                : Colors.transparent,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.sm),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: AppSizes.chapterThumbWidth,
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: skeleton
                          ? DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.onSurface.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(
                                  AppSizes.chapterThumbRadius,
                                ),
                              ),
                            )
                          : AppNetworkImage(
                              url: chapter.thumbnailUrl ?? coverUrl,
                              borderRadius: AppSizes.chapterThumbRadius,
                              memCacheWidth: (AppSizes.chapterThumbWidth * 3)
                                  .round(),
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
                                context.l10n.chapterNumber(
                                  formatChapterNumber(chapter.number),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.title.copyWith(
                                  fontSize: 15,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            if (isRead && !selectionMode) ...<Widget>[
                              const SizedBox(width: AppSizes.xs),
                              Icon(
                                PhosphorIconsRegular.checkCircle,
                                size: 14,
                                color: scheme.primary,
                              ),
                            ],
                          ],
                        ),
                        if (sizeLabel != null) ...<Widget>[
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            sizeLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (chapter.publishedAt != null &&
                            sizeLabel == null) ...<Widget>[
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            formatRelativeTime(
                              context.l10n,
                              chapter.publishedAt!,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (selectionMode)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(child: _SelectionCheck(selected: selected)),
                    )
                  else if (downloadProgress != null)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            value: downloadProgress == 0
                                ? null
                                : downloadProgress!.clamp(0.0, 1.0),
                            strokeWidth: 2.4,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    )
                  else if (isDownloaded)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Icon(
                          PhosphorIconsRegular.checkCircle,
                          size: 21,
                          color: scheme.primary,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      onPressed: onDownload,
                      tooltip: context.l10n.detailsDownloadChapter(
                        formatChapterNumber(chapter.number),
                      ),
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

class _SelectionCheck extends StatelessWidget {
  const _SelectionCheck({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : Colors.transparent,
        border: selected
            ? null
            : Border.all(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                width: 1.5,
              ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Icon(
          PhosphorIconsRegular.check,
          size: 14,
          color: scheme.onPrimary,
        ),
      ),
    );
  }
}
