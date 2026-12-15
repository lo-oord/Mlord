import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/downloads_providers.dart';
import '../../data/download_manager.dart';
import '../../domain/download_models.dart';

/// One chapter download control. It reads only its own chapter state, so a
/// progress write elsewhere never rebuilds this widget.
class ChapterDownloadButton extends ConsumerStatefulWidget {
  const ChapterDownloadButton({
    required this.workKey,
    required this.chapterNumber,
    required this.onStart,
    required this.onRetry,
    required this.onDelete,
    this.enabled = true,
    this.disabledReason,
    super.key,
  });

  /// Composite `sourceId|mangaId` key.
  final String workKey;
  final double chapterNumber;
  final VoidCallback onStart;
  final VoidCallback onRetry;
  final Future<void> Function() onDelete;

  /// False in saved mode: the control stays visible, dimmed and inert.
  final bool enabled;
  final String? disabledReason;

  @override
  ConsumerState<ChapterDownloadButton> createState() =>
      _ChapterDownloadButtonState();
}

class _ChapterDownloadButtonState extends ConsumerState<ChapterDownloadButton> {
  /// The ring never goes back, even when a new page resets the count.
  double _shownProgress = 0;
  double _lastChapter = -1;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final ChapterDownloadInfo info = ref.watch(
      chapterDownloadProvider((widget.workKey, widget.chapterNumber)),
    );
    if (_lastChapter != widget.chapterNumber ||
        info.status == ChapterDownloadStatus.none ||
        info.status == ChapterDownloadStatus.queued) {
      _lastChapter = widget.chapterNumber;
      if (info.status == ChapterDownloadStatus.none ||
          info.status == ChapterDownloadStatus.queued) {
        _shownProgress = 0;
      }
    }
    if (info.progress >= _shownProgress) _shownProgress = info.progress;

    final String label = _label(context, info.status);
    final Widget child = switch (info.status) {
      ChapterDownloadStatus.none => _icon(
        PhosphorIconsRegular.downloadSimple,
        scheme.onSurfaceVariant,
      ),
      ChapterDownloadStatus.queued => _icon(
        PhosphorIconsRegular.clock,
        scheme.onSurfaceVariant.withValues(alpha: 0.75),
      ),
      ChapterDownloadStatus.running => _ring(
        context,
        scheme,
        progress: _shownProgress,
        icon: PhosphorIconsRegular.pause,
        color: scheme.primary,
        percent: true,
        busy: _shownProgress == 0,
      ),
      ChapterDownloadStatus.paused => _ring(
        context,
        scheme,
        progress: _shownProgress,
        icon: PhosphorIconsRegular.play,
        color: scheme.onSurfaceVariant,
        percent: true,
      ),
      ChapterDownloadStatus.waitingNetwork => _ring(
        context,
        scheme,
        progress: _shownProgress,
        icon: PhosphorIconsRegular.cloudSlash,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
        percent: false,
      ),
      ChapterDownloadStatus.completed => _completed(scheme),
      ChapterDownloadStatus.partial => _ring(
        context,
        scheme,
        progress: _shownProgress,
        icon: PhosphorIconsRegular.arrowsClockwise,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
        percent: true,
      ),
      ChapterDownloadStatus.failed => _icon(
        PhosphorIconsRegular.warningCircle,
        scheme.error.withValues(alpha: 0.8),
      ),
    };

    final String shownLabel = widget.enabled
        ? label
        : widget.disabledReason ?? label;
    return Tooltip(
      message: shownLabel,
      child: Semantics(
        label: shownLabel,
        button: true,
        enabled: widget.enabled,
        child: Opacity(
          opacity: widget.enabled ? 1 : 0.38,
          child: SizedBox(
            width: 48,
            height: 48,
            child: InkResponse(
              radius: 24,
              onTap: widget.enabled ? () => _onTap(info) : null,
              onLongPress:
                  widget.enabled &&
                      (info.status == ChapterDownloadStatus.failed ||
                          info.status == ChapterDownloadStatus.partial)
                  ? widget.onRetry
                  : null,
              child: Center(
                child: RepaintBoundary(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.8,
                                end: 1,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                    child: KeyedSubtree(
                      key: ValueKey<String>(info.status.name),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onTap(ChapterDownloadInfo info) async {
    switch (info.status) {
      case ChapterDownloadStatus.none:
        widget.onStart();
      case ChapterDownloadStatus.completed:
        await widget.onDelete();
      case ChapterDownloadStatus.failed:
      case ChapterDownloadStatus.partial:
        widget.onRetry();
      case ChapterDownloadStatus.queued:
      case ChapterDownloadStatus.running:
        await _control(info, pause: true);
      case ChapterDownloadStatus.paused:
      case ChapterDownloadStatus.waitingNetwork:
        await _control(info, pause: false);
    }
  }

  Future<void> _control(
    ChapterDownloadInfo info, {
    required bool pause,
  }) async {
    final String? jobId = info.jobId;
    if (jobId == null) return;
    final DownloadManager manager = ref.read(downloadManagerProvider);
    final DownloadJob? job = await _jobOf(jobId);
    if (job == null) return;
    if (pause) {
      await manager.pause(job);
    } else {
      await manager.resume(job);
    }
  }

  Future<DownloadJob?> _jobOf(String jobId) async {
    final DownloadSnapshot? snapshot = ref
        .read(downloadSnapshotProvider)
        .value;
    if (snapshot == null) return null;
    for (final DownloadJob job in snapshot.jobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }

  String _label(BuildContext context, ChapterDownloadStatus status) {
    final AppLocalizations l10n = context.l10n;
    final String chapter = l10n.detailsDownloadChapter(
      widget.chapterNumber.toStringAsFixed(
        widget.chapterNumber == widget.chapterNumber.roundToDouble() ? 0 : 1,
      ),
    );
    return switch (status) {
      ChapterDownloadStatus.none => chapter,
      ChapterDownloadStatus.queued => l10n.downloadsStatusQueued,
      ChapterDownloadStatus.running => l10n.downloadsStatusRunning,
      ChapterDownloadStatus.paused => l10n.downloadsStatusPaused,
      ChapterDownloadStatus.waitingNetwork => l10n.downloadsStatusWaitingNetwork,
      ChapterDownloadStatus.completed => l10n.downloadsDownloaded,
      ChapterDownloadStatus.partial => l10n.downloadsStatusPartial,
      ChapterDownloadStatus.failed => l10n.downloadsStatusFailed,
    };
  }

  Widget _icon(IconData icon, Color color) =>
      Icon(icon, size: 21, color: color);

  Widget _completed(ColorScheme scheme) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (BuildContext context, double scale, Widget? child) =>
          Transform.scale(scale: scale, child: child),
      child: Icon(
        PhosphorIconsRegular.checkCircle,
        size: 22,
        color: scheme.primary,
      ),
    );
  }

  Widget _ring(
    BuildContext context,
    ColorScheme scheme, {
    required double progress,
    required IconData icon,
    required Color color,
    required bool percent,
    bool busy = false,
  }) {
    final int value = (progress * 100).clamp(0, 100).round();
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress.clamp(0, 1)),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOut,
            builder: (BuildContext context, double value, Widget? child) {
              return SizedBox.expand(
                child: CircularProgressIndicator(
                  value: busy ? null : value,
                  strokeWidth: 2.4,
                  color: color,
                  backgroundColor: scheme.onSurface.withValues(alpha: 0.12),
                ),
              );
            },
          ),
          if (percent)
            Text(
              '$value%',
              style: AppTextStyles.label.copyWith(
                fontSize: 8.5,
                height: 1,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            Icon(icon, size: 13, color: color),
          if (percent)
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surfaceContainerHigh,
                ),
                child: Icon(icon, size: 10, color: color),
              ),
            ),
        ],
      ),
    );
  }
}
