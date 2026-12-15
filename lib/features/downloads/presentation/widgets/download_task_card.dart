import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/domain/source_ref.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/size_format.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../application/downloads_providers.dart';
import '../../data/download_engine.dart';
import '../../domain/download_models.dart';
import 'download_texts.dart';

/// One job row: cover, work name, chapter range, progress and actions.
class DownloadTaskCard extends ConsumerWidget {
  const DownloadTaskCard({required this.job, super.key});

  final DownloadJob job;

  Future<void> _confirmCancel(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.downloadsCancel),
        content: Text(jobChapterLabel(l10n, job)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(downloadManagerProvider).cancel(job);
    if (context.mounted) AppToast.info(context, l10n.downloadsDeleted);
  }

  void _showMenu(BuildContext context, WidgetRef ref, Rect anchor) {
    final AppLocalizations l10n = context.l10n;
    showAppPopupMenu(
      context: context,
      anchor: anchor,
      actions: <AppPopupAction>[
        AppPopupAction(
          label: l10n.downloadsOpenWork,
          icon: PhosphorIconsRegular.bookOpen,
          onSelected: () {
            final MangaRef work = MangaRef.fromKey(job.mangaId);
            context.push(
              AppRoutes.mangaDetail(work.mangaId, source: work.sourceId),
              extra: job.coverPath,
            );
          },
        ),
        AppPopupAction(
          label: l10n.downloadsMoveToFront,
          icon: PhosphorIconsRegular.arrowLineUp,
          onSelected: () => ref.read(downloadManagerProvider).moveToFront(job),
        ),
        AppPopupAction(
          label: l10n.downloadsCancel,
          icon: PhosphorIconsRegular.x,
          danger: true,
          onSelected: () {
            if (context.mounted) _confirmCancel(context, ref);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final JobRuntime? runtime = ref
        .watch(downloadRuntimeProvider)
        .value?[job.id];
    final int speed = runtime?.speed ?? 0;
    final Duration? remaining = DownloadJob.estimate(job, speed);
    final bool paused = job.state == DownloadState.paused;
    final bool failed =
        job.state == DownloadState.failed || job.state == DownloadState.partial;
    final bool active =
        job.state == DownloadState.running || job.state == DownloadState.queued;
    final double progress = jobDisplayProgress(job);
    final GlobalKey moreKey = GlobalKey();

    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: AppSizes.sm),
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppSizes.settingsCardRadius),
          border: Border.all(
            color: failed
                ? scheme.error.withValues(alpha: 0.4)
                : scheme.outlineVariant,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.tileCoverRadius),
              child: SizedBox(
                width: 46,
                height: 64,
                child: job.coverPath.startsWith('/')
                    ? Image.file(
                        File(job.coverPath),
                        fit: BoxFit.cover,
                        cacheWidth: 140,
                        errorBuilder: (
                          BuildContext context,
                          Object error,
                          StackTrace? stack,
                        ) => _CoverFallback(scheme: scheme),
                      )
                    : _CoverFallback(scheme: scheme),
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    job.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 14.5,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${jobChapterLabel(l10n, job)} • ${jobStatusLabel(l10n, job.state)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 11.5,
                      color: jobStateColor(context, job.state),
                    ),
                  ),
                  if (failed) ...<Widget>[
                    const SizedBox(height: AppSizes.xs),
                    Text(
                      job.error == 'no_progress'
                          ? l10n.downloadsFailedNoProgress
                          : '${l10n.downloadsDoneOf(job.completedChapters, job.chapters.length)} • '
                                '${l10n.downloadsStatusFailed}',
                      style: AppTextStyles.label.copyWith(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ] else ...<Widget>[
                    const SizedBox(height: AppSizes.sm),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                      builder:
                          (BuildContext context, double value, Widget? child) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusPill,
                              ),
                              child: LinearProgressIndicator(
                                value: value,
                                minHeight: 4,
                                backgroundColor: scheme.surfaceContainerHigh,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  scheme.primary,
                                ),
                              ),
                            );
                          },
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Row(
                      children: <Widget>[
                        Text(
                          l10n.downloadsProgressPercent(jobPercent(job)),
                          style: AppTextStyles.label.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                        if (speed > 0) ...<Widget>[
                          Text(
                            ' • ${l10n.downloadsSpeed(formatBytes(context, speed))}',
                            style: AppTextStyles.label.copyWith(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (remaining != null && remaining.inSeconds > 0)
                          Text(
                            ' • ${_formatDuration(l10n, remaining)}',
                            style: AppTextStyles.label.copyWith(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSizes.xs),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (active)
                      IconButton(
                        onPressed: () =>
                            ref.read(downloadManagerProvider).pause(job),
                        tooltip: l10n.downloadsPause,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          PhosphorIconsRegular.pause,
                          size: 18,
                          color: scheme.onSurface,
                        ),
                      )
                    else if (paused || failed)
                      IconButton(
                        onPressed: () => failed
                            ? ref.read(downloadManagerProvider).retry(job)
                            : ref.read(downloadManagerProvider).resume(job),
                        tooltip: failed
                            ? l10n.downloadsRetry
                            : l10n.downloadsResume,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          failed
                              ? PhosphorIconsRegular.arrowsClockwise
                              : PhosphorIconsRegular.play,
                          size: 18,
                          color: scheme.primary,
                        ),
                      ),
                    Builder(
                      key: moreKey,
                      builder: (BuildContext buttonContext) => IconButton(
                        onPressed: () {
                          final RenderBox box =
                              buttonContext.findRenderObject()! as RenderBox;
                          _showMenu(
                            context,
                            ref,
                            box.localToGlobal(Offset.zero) & box.size,
                          );
                        },
                        tooltip: l10n.more,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          PhosphorIconsRegular.dotsThreeVertical,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (job.state == DownloadState.waitingNetwork)
                  Icon(
                    PhosphorIconsRegular.wifiSlash,
                    size: 15,
                    color: scheme.tertiary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(AppLocalizations l10n, Duration duration) {
    final int minutes = duration.inMinutes;
    final int seconds = duration.inSeconds % 60;
    final String text =
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
    return l10n.downloadsTimeLeft(text);
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: scheme.surfaceContainerHigh,
      child: Icon(
        PhosphorIconsRegular.bookOpen,
        size: 20,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}
