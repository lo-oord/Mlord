import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mlord/core/domain/manga.dart';
import 'package:mlord/core/domain/manga_filter.dart';
import 'package:mlord/features/manga_details/domain/manga_chapter.dart';
import 'package:mlord/features/manga_details/domain/manga_details.dart';
import 'package:mlord/features/reader/domain/reader_page.dart';
import 'package:mlord/features/sources/domain/manga_source.dart';

/// Prints each step of a live source smoke test and fails at the end with
/// every step that did not pass.
class SmokeRun {
  final List<String> _failures = <String>[];

  Future<void> step(String name, Future<void> Function() body) async {
    final Stopwatch watch = Stopwatch()..start();
    try {
      await body();
      watch.stop();
      stdout.writeln('PASS $name (${watch.elapsedMilliseconds} ms)');
    } on Object catch (error) {
      watch.stop();
      _failures.add('$name: $error');
      stdout.writeln('FAIL $name (${watch.elapsedMilliseconds} ms): $error');
    }
  }

  void finish() {
    expect(_failures, isEmpty, reason: _failures.join('\n'));
  }
}

/// Requests the first page image with the source headers and checks that the
/// host returns 200 and an image content type.
Future<String> verifyImage({
  required String url,
  Map<String, String>? headers,
  http.Client? client,
}) async {
  final http.Client httpClient = client ?? http.Client();
  try {
    final http.Response response = await httpClient
        .get(Uri.parse(url), headers: headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode} for $url');
    }
    final String type =
        response.headers['content-type']?.toLowerCase().trim() ?? '';
    if (!type.startsWith('image/')) {
      throw StateError('Content-Type is "$type", not an image');
    }
    if (response.bodyBytes.isEmpty) {
      throw StateError('Empty image body');
    }
    return '$type ${response.bodyBytes.length} bytes';
  } finally {
    if (client == null) httpClient.close();
  }
}

void expectAscendingUnique(List<double> numbers) {
  expect(numbers, isNotEmpty, reason: 'no chapters');
  for (int i = 1; i < numbers.length; i++) {
    expect(
      numbers[i] > numbers[i - 1],
      isTrue,
      reason: 'chapters not strictly ascending at ${numbers[i - 1]} -> ${numbers[i]}',
    );
  }
}

/// Shared live smoke test used by the newer sources.
void runSourceSmokeTest(MangaSource source, String label) {
  test('$label live smoke test', () async {
    final SmokeRun run = SmokeRun();
    final List<Manga> latest = <Manga>[];

    await run.step('getLatest page 1 and 2', () async {
      final List<Manga> page1 = await source.getLatest(page: 1);
      final List<Manga> page2 = await source.getLatest(page: 2);
      expect(page1, isNotEmpty);
      expect(page2, isNotEmpty);
      final Set<String> firstIds = <String>{
        for (final Manga manga in page1) manga.id,
      };
      bool distinct = false;
      for (final Manga manga in page2) {
        if (!firstIds.contains(manga.id)) distinct = true;
      }
      expect(distinct, isTrue, reason: 'page 2 repeats page 1');
      latest.addAll(page1);
      stdout.writeln(
        '  latest: p1=${page1.length}, p2=${page2.length}, '
        'first="${page1.first.title}"',
      );
    });

    await run.step('search common word', () async {
      List<Manga> results = const <Manga>[];
      for (final String term in <String>['a', 'one', 'ال']) {
        results = await source.search(
          query: term,
          filter: const MangaFilter(),
          offset: 0,
          limit: 10,
        );
        if (results.isNotEmpty) break;
      }
      expect(results, isNotEmpty);
      stdout.writeln(
        '  search: ${results.length} results, first="${results.first.title}"',
      );
    });

    String? chosenId;
    double? chosenChapter;
    await run.step('getDetails for one work', () async {
      expect(latest, isNotEmpty);
      final Manga first = latest.first;
      final MangaDetails details = await source.fetchDetails(first.id);
      expect(details.title.trim(), isNotEmpty);
      expect(details.description.trim(), isNotEmpty);
      expect(details.coverUrl, isNotEmpty);
      chosenId = first.id;
      chosenChapter = details.chapters.isEmpty
          ? null
          : details.chapters.last.number;
      stdout.writeln(
        '  details: "${details.title}", chapters=${details.chapters.length}, '
        'status=${details.status.name}, genres=${details.genres.length}, '
        'year=${details.releaseYear}',
      );
    });

    await run.step('getChapters for a work with more than 20 chapters', () async {
      List<String> candidates = <String>[
        for (final Manga manga in latest) manga.id,
      ];
      String? foundId;
      double? chapterNumber;
      for (final String id in candidates.take(10)) {
        final MangaDetails details = await source.fetchDetails(id);
        if (details.chapters.length > 20) {
          foundId = id;
          chapterNumber = details.chapters.last.number;
          final List<double> numbers = await source.getChapters(id);
          expect(numbers.length, details.chapters.length);
          expectAscendingUnique(numbers);
          expect(
            details.chapters.any((MangaChapter chapter) => chapter.publishedAt != null),
            isTrue,
            reason: 'no chapter dates',
          );
          stdout.writeln(
            '  chapters: "$id" has ${numbers.length} chapters, '
            'last=$chapterNumber, first=${numbers.first}',
          );
          break;
        }
      }
      expect(foundId, isNotNull, reason: 'no work with more than 20 chapters');
      chosenId = foundId;
      chosenChapter = chapterNumber;
    });

    await run.step('getPages and first image request', () async {
      expect(chosenId, isNotNull);
      expect(chosenChapter, isNotNull);
      final List<ReaderPage> pages = await source.getPages(
        chosenId!,
        chosenChapter!,
      );
      expect(pages, isNotEmpty);
      stdout.writeln('  pages: ${pages.length} pages, first=${pages.first.url}');
      final String info = await verifyImage(
        url: pages.first.url,
        headers: pages.first.headers ?? source.imageHeaders,
      );
      stdout.writeln('  image: $info');
    });

    run.finish();
  }, timeout: const Timeout(Duration(minutes: 4)));
}
