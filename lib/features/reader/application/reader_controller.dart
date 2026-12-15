import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../library/application/reading_providers.dart';
import '../../downloads/data/offline_reader_repository.dart';
import '../../downloads/application/downloads_providers.dart';
import '../../sources/application/sources_providers.dart';
import '../../sources/data/empty_source.dart';
import '../domain/reader_page.dart';
import '../domain/reader_repository.dart';
import '../domain/reader_session.dart';
import 'reader_page_cache.dart';

/// Reader data of one source. Disabled sources still serve their works.
final readerRepositoryProvider = Provider.family<ReaderRepository, String>((
  Ref ref,
  String sourceId,
) {
  return OfflineReaderRepository(
    store: ref.watch(downloadStoreProvider),
    source: ref.watch(sourceByIdProvider(sourceId)) ??
        const EmptyReaderRepository(),
    sourceId: sourceId,
  );
});

class ReaderArgs {
  const ReaderArgs({
    required this.sourceId,
    required this.mangaId,
    required this.chapterNumber,
  });

  final String sourceId;
  final String mangaId;
  final double chapterNumber;

  @override
  bool operator ==(Object other) =>
      other is ReaderArgs &&
      other.sourceId == sourceId &&
      other.mangaId == mangaId &&
      other.chapterNumber == chapterNumber;

  @override
  int get hashCode => Object.hash(sourceId, mangaId, chapterNumber);
}

/// Loads chapters around the current page and keeps only three of them.
///
/// Positions are reported by the view, so a scroll frame changes a
/// [ValueNotifier] only and never rebuilds the sliver list.
class ReaderController extends Notifier<ReaderState> {
  ReaderController(this.args);

  final ReaderArgs args;

  final Map<double, Future<void>> _loading = <double, Future<void>>{};
  bool _started = false;
  double _current = 0;

  @override
  ReaderState build() {
    if (!_started) {
      _started = true;
      Future<void>.microtask(_start);
    }
    return ReaderState(
      anchorChapter: args.chapterNumber,
      chapters: <ReaderChapter>[
        ReaderChapter(number: args.chapterNumber, loading: true),
      ],
    );
  }

  Future<void> _start() async {
    // Start the pages of the opened chapter at once, in parallel with the
    // chapter list. The first image no longer waits for every chapter page.
    final Future<void> firstPages = _load(args.chapterNumber);
    try {
      final List<double> numbers = await ref
          .read(readerRepositoryProvider(args.sourceId))
          .getChapters(args.mangaId);
      if (numbers.isEmpty) {
        await firstPages;
        state = state.copyWith(ready: true, failed: true);
        return;
      }
      final double start = numbers.contains(args.chapterNumber)
          ? args.chapterNumber
          : _nearest(numbers, args.chapterNumber);
      _current = start;
      if (start == args.chapterNumber) {
        await firstPages;
      } else {
        await _load(start);
      }
      final ReaderChapter? opened = state.chapter(start);
      state = state.copyWith(
        chapterNumbers: numbers,
        anchorChapter: start,
        ready: true,
        chapters: <ReaderChapter>[
          opened ?? ReaderChapter(number: start, loading: true),
        ],
        version: state.version + 1,
      );
      // The next and previous chapters are fetched now, before the reader
      // gets close to either end of this chapter.
      _prefetch(start, 0, 1, initial: true);
    } catch (_) {
      state = state.copyWith(ready: true, failed: true);
    }
  }

  double _nearest(List<double> numbers, double target) {
    double best = numbers.first;
    for (final double number in numbers) {
      if ((number - target).abs() < (best - target).abs()) best = number;
    }
    return best;
  }

  /// Called by the view for every position change.
  void reportPosition({
    required double chapter,
    required int page,
    required int pageCount,
    required double progress,
  }) {
    final bool changed = _current != 0 && _current != chapter;
    if (changed) {
      _markRead(_current);
      _current = chapter;
      _prune(chapter);
    } else {
      _current = chapter;
    }
    if (progress >= 0.9) _markRead(chapter);
    _prefetch(chapter, page, pageCount, progress: progress);
  }

  Future<void> retry(double number) async {
    _upsert(ReaderChapter(number: number, loading: true));
    await _load(number);
  }

  /// Loads one chapter if it is not in memory, used before a chapter jump.
  Future<void> ensure(double number) => _load(number);

  Future<void> _load(double number) {
    final Future<void>? running = _loading[number];
    if (running != null) return running;
    if (state.chapter(number)?.pages != null) return Future<void>.value();
    // A failed chapter waits for the retry button, not for the next scroll.
    if (state.chapter(number)?.failed ?? false) return Future<void>.value();

    final ReaderPageCache cache = ref.read(readerPageCacheProvider);
    final List<ReaderPage>? cached = cache.read(
      args.sourceId,
      args.mangaId,
      number,
    );
    if (cached != null) {
      _upsert(ReaderChapter(number: number, pages: cached));
      state = state.copyWith(version: state.version + 1);
      return Future<void>.value();
    }

    final Future<void> future = _loadFromNetwork(number);
    _loading[number] = future;
    future.whenComplete(() {
      _loading.remove(number);
    });
    return future;
  }

  Future<void> _loadFromNetwork(double number) async {
    _upsert(ReaderChapter(number: number, loading: true));
    try {
      final pages = await ref
          .read(readerRepositoryProvider(args.sourceId))
          .getPages(args.mangaId, number);
      ref
          .read(readerPageCacheProvider)
          .write(args.sourceId, args.mangaId, number, pages);
      _upsert(ReaderChapter(number: number, pages: pages));
    } on ChapterUnavailable {
      _upsert(ReaderChapter(number: number, failed: true, notDownloaded: true));
    } catch (_) {
      _upsert(ReaderChapter(number: number, failed: true));
    } finally {
      state = state.copyWith(version: state.version + 1);
    }
  }

  void _prefetch(
    double chapter,
    int page,
    int pageCount, {
    double progress = 0,
    bool initial = false,
  }) {
    final List<double> numbers = state.chapterNumbers;
    final int index = numbers.indexOf(chapter);
    if (index < 0) return;

    final double ratio = progress > 0
        ? progress
        : (pageCount > 0 ? page / pageCount : 0);
    final bool nearEnd =
        initial ||
        ratio >= 0.5 ||
        (pageCount > 0 && pageCount - page - 1 <= 5);
    final bool nearStart = initial || ratio <= 0.5 || page <= 5;

    if (nearEnd && index + 1 < numbers.length) _load(numbers[index + 1]);
    if (nearStart && index - 1 >= 0) _load(numbers[index - 1]);
  }

  /// Drops the pages of chapters that are two steps away from [chapter].
  void _prune(double chapter) {
    bool changed = false;
    final List<ReaderChapter> next = <ReaderChapter>[];
    for (final ReaderChapter item in state.chapters) {
      if ((item.number - chapter).abs() > 1 && item.isLoaded) {
        changed = true;
        next.add(ReaderChapter(number: item.number));
      } else {
        next.add(item);
      }
    }
    if (changed) {
      state = state.copyWith(chapters: next, version: state.version + 1);
    }
  }

  void _markRead(double number) {
    ref
        .read(readChaptersProvider.notifier)
        .markRead(args.mangaId, number, sourceId: args.sourceId);
  }

  void _upsert(ReaderChapter chapter) {
    final List<ReaderChapter> merged = <ReaderChapter>[
      for (final ReaderChapter item in state.chapters)
        if (item.number != chapter.number) item,
      chapter,
    ]..sort((ReaderChapter a, ReaderChapter b) => a.number.compareTo(b.number));

    state = state.copyWith(chapters: _withPlaceholders(merged));
  }

  /// Keeps the timeline continuous, so offsets between chapters stay exact.
  List<ReaderChapter> _withPlaceholders(List<ReaderChapter> items) {
    if (items.length < 2) return items;
    final List<ReaderChapter> result = <ReaderChapter>[];
    for (int i = 0; i < items.length; i++) {
      result.add(items[i]);
      if (i == items.length - 1) break;
      final double from = items[i].number;
      final double to = items[i + 1].number;
      for (final double number in state.chapterNumbers) {
        if (number > from && number < to) {
          result.add(ReaderChapter(number: number));
        }
      }
    }
    return result;
  }
}

final readerControllerProvider = NotifierProvider.autoDispose
    .family<ReaderController, ReaderState, ReaderArgs>(ReaderController.new);
