import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mlord/core/domain/manga.dart';
import 'package:mlord/core/domain/manga_filter.dart';
import 'package:mlord/features/manga_details/domain/manga_details.dart';
import 'package:mlord/features/reader/domain/reader_page.dart';
import 'package:mlord/features/sources/data/azora_source.dart';

import 'smoke_support.dart';

void main() {
  test('Azora live smoke test', () async {
    final AzoraSource source = AzoraSource();
    final SmokeRun run = SmokeRun();
    final List<Manga> latest = <Manga>[];

    await run.step('getLatest page 1 and 2', () async {
      final List<Manga> page1 = await source.getLatest(page: 1);
      final List<Manga> page2 = await source.getLatest(page: 2);
      expect(page1, isNotEmpty);
      expect(page2, isNotEmpty);
      expect(page1.length, greaterThan(0));
      final Set<String> firstIds = <String>{
        for (final Manga manga in page1) manga.id,
      };
      bool distinct = false;
      for (final Manga manga in page2) {
        if (!firstIds.contains(manga.id)) distinct = true;
      }
      expect(distinct, isTrue, reason: 'page 2 repeats page 1');
      latest.addAll(page1);
      stdout.writeln('  latest: p1=${page1.length}, p2=${page2.length}, '
          'first="${page1.first.title}"');
    });

    await run.step('search common word', () async {
      List<Manga> results = const <Manga>[];
      for (final String term in <String>['a', 'ال']) {
        results = await source.search(
          query: term,
          filter: const MangaFilter(),
          offset: 0,
          limit: 10,
        );
        if (results.isNotEmpty) break;
      }
      expect(results, isNotEmpty);
      stdout.writeln('  search: ${results.length} results, first="${results.first.title}"');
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
      stdout.writeln('  details: "${details.title}", chapters=${details.chapters.length}, '
          'status=${details.status.name}, genres=${details.genres.length}, '
          'year=${details.releaseYear}');
    });

    await run.step('getChapters for a work with more than 20 chapters', () async {
      List<String> candidates = <String>[
        for (final Manga manga in latest) manga.id,
        ...<String>[
          for (final Manga manga in await source.search(
            query: 'a',
            filter: const MangaFilter(),
            offset: 0,
            limit: 20,
          ))
            manga.id,
        ],
      ];
      candidates = candidates.toSet().toList();
      String? foundId;
      double? chapterNumber;
      for (final String id in candidates.take(12)) {
        final MangaDetails details = await source.fetchDetails(id);
        if (details.chapters.length > 20) {
          foundId = id;
          chapterNumber = details.chapters.last.number;
          final List<double> numbers = await source.getChapters(id);
          expect(numbers.length, details.chapters.length);
          expectAscendingUnique(numbers);
          expect(
            details.chapters.any((chapter) => chapter.publishedAt != null),
            isTrue,
            reason: 'no chapter dates',
          );
          stdout.writeln('  chapters: "$id" has ${numbers.length} chapters, '
              'last=$chapterNumber, first=${numbers.first}');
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
