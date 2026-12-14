enum DownloadStatus { pending, downloading, paused, completed, failed }

class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.mangaId,
    required this.mangaTitle,
    required this.chapterNumber,
    required this.status,
    this.progress = 0,
    this.sizeBytes = 0,
  });

  factory DownloadTask.fromJson(Map<String, Object?> json) {
    final String statusName = json['status'] as String? ?? '';
    return DownloadTask(
      id: json['id'] as String? ?? '',
      mangaId: json['mangaId'] as String? ?? '',
      mangaTitle: json['mangaTitle'] as String? ?? '',
      chapterNumber: (json['chapterNumber'] as num?)?.toInt() ?? 1,
      status: DownloadStatus.values.firstWhere(
        (DownloadStatus status) => status.name == statusName,
        orElse: () => DownloadStatus.pending,
      ),
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String mangaId;
  final String mangaTitle;
  final int chapterNumber;
  final DownloadStatus status;
  final double progress;
  final int sizeBytes;

  bool get isCompleted => status == DownloadStatus.completed;

  DownloadTask copyWith({DownloadStatus? status, double? progress}) {
    return DownloadTask(
      id: id,
      mangaId: mangaId,
      mangaTitle: mangaTitle,
      chapterNumber: chapterNumber,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      sizeBytes: sizeBytes,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'mangaId': mangaId,
        'mangaTitle': mangaTitle,
        'chapterNumber': chapterNumber,
        'status': status.name,
        'progress': progress,
        'sizeBytes': sizeBytes,
      };
}
