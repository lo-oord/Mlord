import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/size_format.dart';
import '../../domain/download_task.dart';

class DownloadTaskCard extends StatelessWidget {
  const DownloadTaskCard({
    required this.task,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
    super.key,
  });

  final DownloadTask task;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final String status = switch (task.status) {
      DownloadStatus.pending => l10n.downloadsStatusPending,
      DownloadStatus.downloading => l10n.downloadsStatusDownloading,
      DownloadStatus.paused => l10n.downloadsStatusPaused,
      DownloadStatus.completed => l10n.downloadsStatusCompleted,
      DownloadStatus.failed => l10n.downloadsStatusFailed,
    };
    final bool canPause = task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.pending;
    final bool canResume = task.status == DownloadStatus.paused ||
        task.status == DownloadStatus.failed;

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSizes.sm),
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
              child: Icon(
                PhosphorIconsRegular.bookOpen,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    task.mangaTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 14.5,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.downloadsChapter(task.chapterNumber)} • $status'
                    '${task.sizeBytes > 0 ? ' • ${formatBytes(context, task.sizeBytes)}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (!task.isCompleted) ...<Widget>[
                    const SizedBox(height: AppSizes.sm),
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppSizes.radiusPill),
                      child: LinearProgressIndicator(
                        value: task.progress.clamp(0.0, 1.0),
                        minHeight: 4,
                        backgroundColor: scheme.surfaceContainerHigh,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(scheme.primary),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!task.isCompleted) ...<Widget>[
              const SizedBox(width: AppSizes.xs),
              if (canPause)
                IconButton(
                  onPressed: onPause,
                  tooltip: l10n.downloadsPause,
                  icon: Icon(
                    PhosphorIconsRegular.pause,
                    size: 19,
                    color: scheme.onSurface,
                  ),
                ),
              if (canResume)
                IconButton(
                  onPressed: onResume,
                  tooltip: l10n.downloadsResume,
                  icon: Icon(
                    PhosphorIconsRegular.play,
                    size: 19,
                    color: scheme.onSurface,
                  ),
                ),
              IconButton(
                onPressed: onCancel,
                tooltip: l10n.downloadsCancel,
                icon: Icon(
                  PhosphorIconsRegular.x,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
