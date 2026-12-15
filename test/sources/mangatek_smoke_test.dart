import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mlord/core/domain/manga.dart';
import 'package:mlord/core/domain/manga_filter.dart';
import 'package:mlord/core/storage/source_image_provider.dart';
import 'package:mlord/features/manga_details/domain/manga_details.dart';
import 'package:mlord/features/reader/domain/reader_page.dart';
import 'package:mlord/features/sources/data/mangatek_source.dart';

import 'smoke_support.dart';

void main() {
  test('MangaTek live smoke test', () async {
    final MangaTekSource source = MangaTekSource();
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
      expect(
        page2.any((Manga manga) => !firstIds.contains(manga.id)),
        isTrue,
        reason: 'page 2 repeats page 1',
      );
      latest.addAll(page1);
      stdout.writeln('  latest: p1=${page1.length}, p2=${page2.length}, '
          'first="${page1.first.title}"');
    });

    await run.step('search common word', () async {
      final List<Manga> results = await source.search(
        query: 'a',
        filter: const MangaFilter(),
        offset: 0,
        limit: 10,
      );
      expect(results, isNotEmpty);
      stdout.writeln('  search: ${results.length} results, first="${results.first.title}"');
    });

    String? chosenId;
    await run.step('getDetails for one work', () async {
      expect(latest, isNotEmpty);
      final Manga first = latest.first;
      final MangaDetails details = await source.fetchDetails(first.id);
      expect(details.title.trim(), isNotEmpty);
      expect(details.coverUrl, isNotEmpty);
      chosenId = first.id;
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
      for (final String id in candidates.take(12)) {
        final MangaDetails details = await source.fetchDetails(id);
        if (details.chapters.length > 20) {
          foundId = id;
          final List<double> numbers = await source.getChapters(id);
          expect(numbers.length, details.chapters.length);
          expectAscendingUnique(numbers);
          expect(
            details.chapters.any((chapter) => chapter.publishedAt != null),
            isTrue,
            reason: 'no chapter dates',
          );
          stdout.writeln('  chapters: "$id" has ${numbers.length} chapters, '
              'last=${numbers.last}, first=${numbers.first}');
          break;
        }
      }
      expect(foundId, isNotNull, reason: 'no work with more than 20 chapters');
      chosenId = foundId;
    });

    await run.step('getPages, overlay and plain chapters, image request', () async {
      expect(chosenId, isNotNull);
      final MangaDetails details = await source.fetchDetails(chosenId!);
      List<ReaderPage> pagesWithOverlay = const <ReaderPage>[];
      List<ReaderPage> plainPages = const <ReaderPage>[];
      List<ReaderPage> firstPages = const <ReaderPage>[];
      for (final chapter in details.chapters.reversed.take(6)) {
        final List<ReaderPage> pages = await source.getPages(
          chosenId!,
          chapter.number,
        );
        if (pages.isEmpty) continue;
        firstPages = pages;
        if (pages.any((ReaderPage page) => hasOverlayUrl(page.url))) {
          pagesWithOverlay = pages;
        } else {
          plainPages = pages;
        }
        if (pagesWithOverlay.isNotEmpty && plainPages.isNotEmpty) break;
      }
      expect(firstPages, isNotEmpty);
      stdout.writeln('  pages: ${firstPages.length} pages; '
          'translated=${pagesWithOverlay.length}, plain=${plainPages.length}');
      final ReaderPage sample =
          pagesWithOverlay.isNotEmpty ? pagesWithOverlay.first : firstPages.first;
      final Uri uri = Uri.parse(sample.url);
      final String info = await verifyImage(
        url: uri.removeFragment().toString(),
        headers: sample.headers ?? source.imageHeaders,
      );
      stdout.writeln('  image: $info');
    });

    run.finish();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
