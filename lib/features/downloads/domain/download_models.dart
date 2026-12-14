import 'dart:math' as math;

/// State of one download job (one work, many chapters).
enum DownloadState {
  queued,
  running,
  paused,
  waitingNetwork,
  completed,
  partial,
  failed,
  canceled;

  bool get isActive =>
      this == queued ||
      this == running ||
      this == paused ||
      this == waitingNetwork;

  bool get isFinished => this == completed || this == partial;
}

/// State of one chapter inside a job.
enum ChapterDownloadState { queued, running, completed, failed }

/// One chapter of a [DownloadJob].
class DownloadChapter {
  const DownloadChapter({
    required this.mangaId,
    required this.number,
    required this.title,
    required this.state,
    required this.pageCount,
    required this.donePages,
    required this.bytes,
  });

  final String mangaId;
  final double number;
  final String? title;
  final ChapterDownloadState state;
  final int pageCount;
  final int donePages;
  final int bytes;

  bool get isDone => state == ChapterDownloadState.completed;
  double get progress => pageCount == 0 ? 0 : donePages / pageCount;
}

/// One work with one or more chapters, shown as a single row.
class DownloadJob {
  const DownloadJob({
    required this.id,
    required this.mangaId,
    required this.title,
    required this.coverPath,
    required this.state,
    required this.chapters,
    required this.createdAt,
    this.error,
    this.speedBytes,
    this.remaining,
  });

  final String id;
  final String mangaId;
  final String title;
  final String coverPath;
  final DownloadState state;
  final List<DownloadChapter> chapters;
  final DateTime createdAt;
  final String? error;

  /// Filled while the job is running.
  final int? speedBytes;
  final Duration? remaining;

  int get totalPages =>
      chapters.fold<int>(0, (int sum, DownloadChapter c) => sum + c.pageCount);
  int get donePages =>
      chapters.fold<int>(0, (int sum, DownloadChapter c) => sum + c.donePages);
  int get totalBytes =>
      chapters.fold<int>(0, (int sum, DownloadChapter c) => sum + c.bytes);

  /// Bytes already on disk. Only finished pages add bytes.
  int get doneBytes => chapters.fold<int>(
    0,
    (int sum, DownloadChapter c) =>
        sum +
        (c.pageCount == 0 ? 0 : (c.bytes * c.donePages / c.pageCount).round()),
  );

  double get progress {
    final int total = totalPages;
    if (total == 0) return 0;
    return (donePages / total).clamp(0.0, 1.0);
  }

  int get completedChapters =>
      chapters.where((DownloadChapter c) => c.isDone).length;

  double get firstChapter => chapters.isEmpty ? 0 : chapters.first.number;
  double get lastChapter => chapters.isEmpty ? 0 : chapters.last.number;

  DownloadJob copyWith({
    DownloadState? state,
    String? error,
    List<DownloadChapter>? chapters,
    int? speedBytes,
    Duration? remaining,
  }) {
    return DownloadJob(
      id: id,
      mangaId: mangaId,
      title: title,
      coverPath: coverPath,
      state: state ?? this.state,
      chapters: chapters ?? this.chapters,
      createdAt: createdAt,
      error: error,
      speedBytes: speedBytes ?? this.speedBytes,
      remaining: remaining ?? this.remaining,
    );
  }

  /// Total progress of the queue, equal to the system notification value.
  static double jobProgress(DownloadJob job) => job.progress;

  /// Estimated seconds left at the current speed.
  static Duration? estimate(DownloadJob job, int? speed) {
    if (speed == null || speed <= 0) return job.remaining;
    final int left = job.totalBytes - job.doneBytes;
    if (left <= 0) return Duration.zero;
    return Duration(seconds: math.max(1, (left / speed).round()));
  }
}

/// One downloaded work, with all its finished chapters.
class DownloadedManga {
  const DownloadedManga({
    required this.mangaId,
    required this.title,
    required this.coverPath,
    required this.chapterCount,
    required this.bytes,
    required this.updatedAt,
  });

  final String mangaId;
  final String title;
  final String coverPath;
  final int chapterCount;
  final int bytes;
  final DateTime updatedAt;
}

/// Whole download state, sent to the UI as one immutable value.
class DownloadSnapshot {
  const DownloadSnapshot({
    this.jobs = const <DownloadJob>[],
    this.downloaded = const <DownloadedManga>[],
  });

  final List<DownloadJob> jobs;
  final List<DownloadedManga> downloaded;

  List<DownloadJob> get active => jobs
      .where((DownloadJob job) => job.state.isActive)
      .toList(growable: false);

  List<DownloadJob> get running => jobs
      .where((DownloadJob job) => job.state == DownloadState.running)
      .toList(growable: false);

  int get totalBytes => downloaded.fold<int>(
    0,
    (int sum, DownloadedManga manga) => sum + manga.bytes,
  );

  DownloadJob? jobOf(String mangaId) {
    for (final DownloadJob job in jobs) {
      if (job.mangaId == mangaId && job.state.isActive) return job;
    }
    return null;
  }
}
