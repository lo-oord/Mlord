import '../../manga_details/domain/manga_chapter.dart';

/// Stable id of one chapter, derived from its number.
///
/// Every source returns chapter numbers as doubles, so this id is the same
/// before and after a restart and does not depend on a source implementation.
String chapterSignalId(double number) {
  if (number == number.roundToDouble()) return number.toInt().toString();
  return number
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

class ChapterWatchState {
  const ChapterWatchState({
    required this.knownIds,
    required this.highestChapter,
    required this.lastCheckedAt,
    required this.notifiedIds,
  });

  final Set<String> knownIds;
  final double highestChapter;
  final DateTime lastCheckedAt;
  final Set<String> notifiedIds;
}

class ChapterWatchOutcome {
  const ChapterWatchOutcome({required this.fresh, required this.seeded});

  /// New chapters to notify about, ascending by number.
  final List<MangaChapter> fresh;

  /// True when this check only recorded the current state of a new work.
  final bool seeded;
}

/// Result of one stored check, kept small so it can cross isolates.
class ChapterWatchUpdate {
  const ChapterWatchUpdate({
    required this.accepted,
    required this.sourceId,
    required this.mangaId,
    required this.chapterNumbers,
  });

  final bool accepted;
  final String sourceId;
  final String mangaId;
  final List<double> chapterNumbers;
}
