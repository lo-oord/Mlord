import 'dart:convert';

import '../../../core/l10n/l10n.dart';

/// One system notification of a work with new chapters.
class ChapterNotice {
  const ChapterNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
    required this.workKey,
    this.coverPath,
  });

  /// Fixed id per work, so a newer alert replaces the old one of the work.
  final int id;
  final String title;
  final String body;
  final String payload;
  final String workKey;
  final String? coverPath;
}

/// Payload of a chapter notification tap. It is URL-safe and small.
class ChapterTapPayload {
  const ChapterTapPayload({
    required this.sourceId,
    required this.mangaId,
    required this.chapters,
    required this.notificationId,
  });

  final String sourceId;
  final String mangaId;
  final List<double> chapters;
  final String notificationId;

  static const String prefix = 'nl:';

  String encode() {
    final String json = jsonEncode(<String, Object?>{
      's': sourceId,
      'm': mangaId,
      'c': <double>[...chapters],
      'n': notificationId,
    });
    return '$prefix${base64Url.encode(utf8.encode(json)).replaceAll('=', '')}';
  }

  static ChapterTapPayload? tryParse(String value) {
    if (!value.startsWith(prefix)) return null;
    try {
      final String body = value.substring(prefix.length);
      final String padded = body.padRight((body.length + 3) ~/ 4 * 4, '=');
      final Object? decoded = jsonDecode(
        utf8.decode(base64Url.decode(padded)),
      );
      if (decoded is! Map<String, dynamic>) return null;
      final String sourceId = decoded['s'] as String? ?? '';
      final String mangaId = decoded['m'] as String? ?? '';
      final String notificationId = decoded['n'] as String? ?? '';
      final List<double> chapters = <double>[
        for (final Object? item in decoded['c'] as List<dynamic>? ?? <dynamic>[])
          if (item is num) item.toDouble(),
      ];
      if (mangaId.isEmpty) return null;
      return ChapterTapPayload(
        sourceId: sourceId,
        mangaId: mangaId,
        chapters: chapters,
        notificationId: notificationId,
      );
    } on Object {
      return null;
    }
  }
}

String chapterNoticeBody(AppLocalizations l10n, List<double> numbers) {
  final List<double> sorted = <double>[...numbers]..sort();
  String text(double number) => formatChapterNumberForNotice(number);
  if (sorted.length == 1) return l10n.notifSingleChapter(text(sorted.first));
  if (sorted.length == 2) {
    return l10n.notifTwoChapters(text(sorted.first), text(sorted.last));
  }
  bool contiguous = true;
  for (int i = 1; i < sorted.length; i++) {
    if ((sorted[i] - sorted[i - 1] - 1).abs() > 0.001) {
      contiguous = false;
      break;
    }
  }
  if (contiguous) {
    return l10n.notifChapterRange(text(sorted.first), text(sorted.last));
  }
  return l10n.notifManyChapters('${sorted.length}');
}

String formatChapterNumberForNotice(double number) {
  if (number == number.roundToDouble()) return number.toInt().toString();
  return number
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}
