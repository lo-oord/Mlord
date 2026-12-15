import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/domain/source_ref.dart';
import '../../../core/l10n/l10n.dart';
import '../../library/data/shared_prefs_library_repository.dart';
import '../../library/domain/library_entry.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../sources/application/source_registry.dart';
import '../../sources/domain/manga_source.dart';
import '../domain/chapter_notice.dart';
import '../domain/chapter_watch_state.dart';
import '../domain/notification_item.dart';
import '../domain/notification_repository.dart';
import 'chapter_notification_presenter.dart';
import 'chapter_watch_store.dart';

class _CachedChapters {
  const _CachedChapters(this.at, this.chapters);

  final DateTime at;
  final List<MangaChapter> chapters;
}

/// Checks the library for new chapters and sends one grouped alert per work.
///
/// It runs in the foreground coordinator and in the WorkManager isolate, and
/// uses only the source interface, so any registered source works the same.
class ChapterCheckService {
  ChapterCheckService({
    required this.prefs,
    required this.watchStore,
    required this.inbox,
    required this.notifier,
  });

  final SharedPreferences prefs;
  final ChapterWatchStore watchStore;
  final NotificationRepository inbox;
  final PluginChapterNotifier notifier;

  static const Duration _workTimeout = Duration(seconds: 15);
  static const Duration _totalBudget = Duration(minutes: 8);
  static const Duration _cacheLife = Duration(minutes: 10);
  static const int _concurrency = 3;
  static final Map<String, _CachedChapters> _cache =
      <String, _CachedChapters>{};

  /// Records the current chapters of one work when it joins the library.
  Future<void> seedWork({
    required String sourceId,
    required String mangaId,
  }) async {
    final SourceRegistry registry = SourceRegistry.instance;
    if (registry.all.isEmpty) registry.registerDefaults();
    final MangaSource? source = registry.byId(
      sourceId.isEmpty ? registry.defaultSourceId : sourceId,
    );
    if (source == null) return;
    try {
      final List<MangaChapter> chapters = await _chaptersFor(
        source,
        source.info.id,
        mangaId,
      );
      await watchStore.seedIfAbsent(
        sourceId: source.info.id,
        mangaId: mangaId,
        chapters: chapters,
      );
    } on Object {
      // The next periodic check records the baseline without a notification.
    }
  }

  Future<List<MangaChapter>> _chaptersFor(
    MangaSource source,
    String sourceId,
    String mangaId,
  ) async {
    final String key = mangaKey(sourceId, mangaId);
    final DateTime now = DateTime.now();
    final _CachedChapters? cached = _cache[key];
    if (cached != null && now.difference(cached.at) < _cacheLife) {
      return cached.chapters;
    }
    final List<MangaChapter> chapters = await source
        .fetchChapters(mangaId)
        .timeout(_workTimeout);
    _cache[key] = _CachedChapters(now, chapters);
    return chapters;
  }

  Future<void> checkAll({required AppLocalizations l10n}) async {
    final SourceRegistry registry = SourceRegistry.instance;
    if (registry.all.isEmpty) registry.registerDefaults();
    final List<LibraryEntry> entries = SharedPrefsLibraryRepository(
      prefs,
    ).read().values.toList(growable: false);
    if (entries.isEmpty) return;

    final List<ChapterNotice> notices = <ChapterNotice>[];
    final DateTime deadline = DateTime.now().add(_totalBudget);
    int next = 0;

    Future<void> worker() async {
      while (true) {
        if (DateTime.now().isAfter(deadline)) return;
        final int index = next++;
        if (index >= entries.length) return;
        try {
          await _checkEntry(
            entry: entries[index],
            registry: registry,
            l10n: l10n,
            notices: notices,
            deadline: deadline,
          );
        } on Object {
          // A source failure is ignored; the next cycle tries again.
        }
      }
    }

    await Future.wait(<Future<void>>[
      for (int i = 0; i < _concurrency; i++) worker(),
    ]);

    if (notices.isEmpty) return;
    notices.sort(
      (ChapterNotice a, ChapterNotice b) => a.title.compareTo(b.title),
    );
    await notifier.showBatch(notices: notices, l10n: l10n, appName: l10n.appName);
  }

  Future<void> _checkEntry({
    required LibraryEntry entry,
    required SourceRegistry registry,
    required AppLocalizations l10n,
    required List<ChapterNotice> notices,
    required DateTime deadline,
  }) async {
    if (DateTime.now().isAfter(deadline)) return;
    final String sourceId = entry.sourceId.isEmpty
        ? registry.defaultSourceId
        : entry.sourceId;
    final MangaSource? source = registry.byId(sourceId);
    if (source == null) return;

    final List<MangaChapter> chapters = await _chaptersFor(
      source,
      sourceId,
      entry.mangaId,
    );
    if (chapters.isEmpty) return;
    final String workKey = mangaKey(sourceId, entry.mangaId);
    final ChapterWatchOutcome outcome = await watchStore.applyCheck(
      sourceId: sourceId,
      mangaId: entry.mangaId,
      chapters: chapters,
    );
    if (outcome.seeded || outcome.fresh.isEmpty) return;
    if (DateTime.now().isAfter(deadline)) return;

    final List<double> numbers = <double>[
      for (final MangaChapter chapter in outcome.fresh) chapter.number,
    ];
    final String title = entry.title.trim().isEmpty
        ? entry.mangaId
        : entry.title.trim();
    final String body = chapterNoticeBody(l10n, numbers);
    final String ids = numbers
        .map(chapterSignalId)
        .join(',');
    final String inboxId = 'chapter:$workKey:$ids';
    final DateTime now = DateTime.now();
    // The lowest fresh chapter is the first unread target.
    final double firstChapter = numbers.first;

    await inbox.append(
      NotificationItem(
        id: inboxId,
        type: NotificationType.newChapter,
        title: title,
        body: body,
        createdAt: now,
        mangaId: workKey,
        chapter: firstChapter,
      ),
    );

    final String? cover = await _coverFor(entry.coverUrl, source, workKey);
    final String payload = ChapterTapPayload(
      sourceId: sourceId,
      mangaId: entry.mangaId,
      chapters: numbers,
      notificationId: inboxId,
    ).encode();
    notices.add(
      ChapterNotice(
        id: chapterNotificationId(workKey),
        title: title,
        body: body,
        payload: payload,
        workKey: workKey,
        coverPath: cover,
      ),
    );
  }

  /// Loads the cover with the headers of its source and shrinks it to about
  /// 256 pixels, because Android silently rejects a big bitmap.
  Future<String?> _coverFor(
    String coverUrl,
    MangaSource source,
    String workKey,
  ) async {
    if (coverUrl.isEmpty) return null;
    try {
      final Directory temp = await getTemporaryDirectory();
      final Directory dir = Directory(p.join(temp.path, 'chapter_covers'));
      if (!await dir.exists()) await dir.create(recursive: true);
      final int hash = chapterNotificationId(workKey) & 0xfffffff;
      final File target = File(p.join(dir.path, 'cover_$hash.png'));
      if (await target.exists() && await target.length() > 0) {
        return target.path;
      }
      final http.Response response = await http
          .get(Uri.parse(coverUrl), headers: source.imageHeaders)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        return null;
      }
      final ui.Codec codec = await ui.instantiateImageCodec(
        response.bodyBytes,
        targetWidth: 256,
        allowUpscaling: false,
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      final ui.Image image = frame.image;
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      final int width = image.width;
      final int height = image.height;
      image.dispose();
      codec.dispose();
      if (data == null || width <= 0 || height <= 0) return null;
      await target.writeAsBytes(data.buffer.asUint8List(), flush: true);
      return target.path;
    } on Object {
      return null;
    }
  }
}
