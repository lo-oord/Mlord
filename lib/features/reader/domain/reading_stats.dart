/// Local daily reading totals. The day key is `yyyy-MM-dd` in local time.
class DailyReadingStats {
  const DailyReadingStats({
    required this.secondsRead,
    required this.chaptersRead,
    required this.clientUpdatedAt,
  });

  final int secondsRead;
  final int chaptersRead;
  final DateTime clientUpdatedAt;

  DailyReadingStats copyWith({
    int? secondsRead,
    int? chaptersRead,
    DateTime? clientUpdatedAt,
  }) {
    return DailyReadingStats(
      secondsRead: secondsRead ?? this.secondsRead,
      chaptersRead: chaptersRead ?? this.chaptersRead,
      clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
    );
  }
}

String dayKey(DateTime date) {
  final String month = date.month.toString().padLeft(2, '0');
  final String day = date.day.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-$month-$day';
}
