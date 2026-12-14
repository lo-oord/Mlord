import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/format.dart';
import '../../domain/download_models.dart';

/// "Chapter 5", "Chapters 5–8 (2 of 5)" or "3 chapters".
String jobChapterLabel(AppLocalizations l10n, DownloadJob job) {
  if (job.chapters.isEmpty) return '';
  if (job.chapters.length == 1) {
    return l10n.downloadsChapter(formatChapterNumber(job.firstChapter));
  }
  return '${l10n.downloadsChaptersRange(formatChapterNumber(job.firstChapter), formatChapterNumber(job.lastChapter))} '
      '(${l10n.downloadsOfTotal('${job.completedChapters}', '${job.chapters.length}')})';
}

String jobStatusLabel(AppLocalizations l10n, DownloadState state) {
  return switch (state) {
    DownloadState.queued => l10n.downloadsStatusQueued,
    DownloadState.running => l10n.downloadsStatusDownloading,
    DownloadState.paused => l10n.downloadsStatusPaused,
    DownloadState.waitingNetwork => l10n.downloadsStatusWaitingNetwork,
    DownloadState.completed => l10n.downloadsStatusCompleted,
    DownloadState.partial => l10n.downloadsStatusPartial,
    DownloadState.failed => l10n.downloadsStatusFailed,
    DownloadState.canceled => l10n.downloadsStatusCanceled,
  };
}

/// Progress that never goes backwards and shows exactly 100% when finished.
double jobDisplayProgress(DownloadJob job) {
  if (job.state.isFinished) return 1;
  return job.progress.clamp(0.0, 0.99);
}

int jobPercent(DownloadJob job) => (jobDisplayProgress(job) * 100).round();

String chapterRangeLabel(AppLocalizations l10n, DownloadChapter chapter) =>
    l10n.downloadsChapter(formatChapterNumber(chapter.number));

Color jobStateColor(BuildContext context, DownloadState state) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  return switch (state) {
    DownloadState.failed || DownloadState.partial => scheme.error,
    DownloadState.waitingNetwork || DownloadState.paused => scheme.tertiary,
    DownloadState.completed => scheme.primary,
    _ => scheme.onSurfaceVariant,
  };
}
