import 'dart:convert';
import 'dart:math' as math;

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../latest/domain/manga_meta.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../reader/domain/reader_page.dart';
import '../domain/manga_source.dart';
import '../domain/source_exception.dart';
import '../domain/source_info.dart';
import 'source_net.dart';

/// Lava Scans (lavascans.com), HTML scraper.
class LavaScansSource implements MangaSource {
  LavaScansSource({SourceHttp? http}) : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'lavascans',
    name: 'Lava Scans',
    logoAsset: 'assets/sources/lavascans.png',
    homepage: 'https://lavascans.com',
    language: 'ar',
  );

  static const String _baseUrl = 'https://lavascans.com';

  final SourceHttp _http;
  final Map<String, String> _chapterUrls = <String, String>{};

  Map<String, String> get _headers => sourceHeaders(referer: '$_baseUrl/');

  @override
  SourceInfo get info => _info;

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/'),
    'Origin': _baseUrl,
  };

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  Future<({int status, String body})> _request(
    String url, {
    Map<String, String>? headers,
  }) async {
    final response = await _http.get(
      Uri.parse(url),
      headers: headers ?? _headers,
    );
    return (
      status: response.statusCode,
      body: utf8.decode(response.bodyBytes, allowMalformed: true),
    );
  }

  Future<String> _getHtml(String url, {Map<String, String>? headers}) async {
    final result = await _request(url, headers: headers);
    if (result.status != 200) {
      throw SourceException('HTTP ${result.status}');
    }
    return result.body;
  }

  String? _attr(dom.Element? el, List<String> names) {
    if (el == null) return null;
    for (final String name in names) {
      final String value = (el.attributes[name] ?? '').trim();
      if (value.isEmpty) continue;
      final String lower = value.toLowerCase();
      if (lower.startsWith('data:') ||
          lower.contains('blank.gif') ||
          lower.contains('readerarea.svg')) {
        continue;
      }
      return value;
    }
    return null;
  }

  // ============================== Catalogue ==============================

  List<Manga> _parseCards(dom.Document doc) {
    final List<Manga> result = <Manga>[];
    final Set<String> seen = <String>{};
    for (final dom.Element card in doc.querySelectorAll(
      '.magma-card, .pop-card, .legend-card, .listupd .bs, .listupd .bsx',
    )) {
      final dom.Element? link =
          card.querySelector('a[href*="/manga/"]') ??
          card.querySelector('a[href*="/series/"]') ??
          card.querySelector('a[href]');
      final String href = (link?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final String slug = safeIdFromUrl(href);
      if (slug.isEmpty || !seen.add(slug)) continue;
      final dom.Element? img = card.querySelector(
        '.magma-bg img, .pop-poster img, .legend-img img, .legend-img, .limit img, img',
      );
      String title = cleanText(
        card.querySelector(
                  '.magma-title a, .pop-name, .legend-title a, .tt a, .tt',
                )?.text ??
            img?.attributes['alt'] ??
            '',
      );
      if (title.isEmpty) continue;
      double latest = 0;
      for (final dom.Element ch in card.querySelectorAll(
        '.ch-item, .chapter-item a, .ep a',
      )) {
        final double? number =
            parseChapterNumber(ch.attributes['data-ch']) ??
            parseChapterNumber(ch.text);
        if (number != null && number > latest) latest = number;
      }
      result.add(
        _tag(
          Manga(
            id: slug,
            title: title,
            coverUrl: resolveUrl(
              _baseUrl,
              _attr(img, const <String>[
                    'data-src',
                    'data-lazy-src',
                    'data-original',
                    'src',
                  ]) ??
                  '',
            ),
            genres: const <String>[],
            latestChapter: latest,
            updatedAt: null,
            isNew: false,
            description: '',
            releaseYear: 0,
            rating: 0,
            status: null,
          ),
        ),
      );
    }
    return result;
  }

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final int safePage = page < 1 ? 1 : page;
    final String url = safePage == 1
        ? '$_baseUrl/'
        : '$_baseUrl/page/$safePage/';
    final String html = await _getHtml(url);
    return _parseCards(html_parser.parse(html));
  }

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    final String term = query.trim();
    if (term.isEmpty) return const <Manga>[];
    final int safeOffset = offset < 0 ? 0 : offset;
    final int safeLimit = limit.clamp(1, 100);
    final int page = (safeOffset ~/ safeLimit) + 1;
    final int skip = safeOffset % safeLimit;
    final String url = page == 1
        ? '$_baseUrl/?s=${Uri.encodeQueryComponent(term)}'
        : '$_baseUrl/page/$page/?s=${Uri.encodeQueryComponent(term)}';
    final String html = await _getHtml(url);
    final List<Manga> items = _parseCards(html_parser.parse(html));
    return items.skip(skip).take(safeLimit).toList(growable: false);
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final List<Manga> items = await getLatest();
    return items.take(limit.clamp(1, 60)).toList(growable: false);
  }

  @override
  Future<Manga?> fetchRandom() async {
    final List<Manga> items = await getLatest();
    if (items.isEmpty) return null;
    return items[math.Random().nextInt(items.length)];
  }

  @override
  Future<MangaFacets> fetchFacets() async {
    return const MangaFacets(genres: <String>[], years: <int>[]);
  }

  // ============================== Details ==============================

  Future<({String url, String html})> _detailPage(String mangaId) async {
    final List<String> candidates = <String>[
      '$_baseUrl/manga/$mangaId/',
      '$_baseUrl/series/$mangaId/',
    ];
    for (final String url in candidates) {
      final result = await _request(url);
      if (result.status == 200 && result.body.trim().isNotEmpty) {
        return (url: url, html: result.body);
      }
    }
    throw const SourceException('Work not found');
  }

  List<MangaChapter> _parseChapters(String mangaId, dom.Document doc) {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final dom.Element item in doc.querySelectorAll(
      '.ch-item, #chapterlist li, .eplister li, .clstyle li',
    )) {
      final dom.Element? a = item.querySelector('a[href]') ?? (item.localName == 'a' ? item : null);
      final String href = (a?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final String coin =
          (item.attributes['data-coin'] ??
                  a?.attributes['data-coin'] ??
                  item.querySelector('[data-coin]')?.attributes['data-coin'] ??
                  '')
              .toLowerCase();
      if (coin == 'yes' || coin == '1' || coin == 'true') continue;
      final double? number =
          parseChapterNumber(item.attributes['data-ch']) ??
          parseChapterNumber(a?.attributes['data-ch']) ??
          parseChapterNumber(a?.text ?? '') ??
          parseChapterNumber(safeIdFromUrl(href).replaceAll('-', ' '));
      if (number == null) continue;
      _chapterUrls['$mangaId|${number.toStringAsFixed(3)}'] =
          resolveUrl(_baseUrl, href);
      final String title = cleanText(a?.text ?? '');
      final String label = chapterNumberText(number);
      final String cleanTitle = title
          .replaceFirst(
            RegExp(
              r'^(chapter|ch\\.?|الفصل|فصل)\\s*[0-9٠-٩.]+\\s*[:\\-–]?\\s*',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      final DateTime? date = parseLooseDate(
        item.querySelector('.ch-date, .chapterdate, .date')?.text ?? '',
      );
      byNumber.putIfAbsent(
        number.toStringAsFixed(3),
        () => MangaChapter(
          number: number,
          title: cleanTitle.isEmpty || cleanTitle == label ? null : cleanTitle,
          publishedAt: date,
        ),
      );
    }
    return byNumber.values.toList()
      ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
  }

  Future<({MangaDetails details, dom.Document doc})> _loadDetails(
    String mangaId,
  ) async {
    final page = await _detailPage(mangaId);
    final dom.Document doc = html_parser.parse(page.html);

    String title = cleanText(
      doc.querySelector('.lh-title, .m-title, .entry-title, h1')?.text ?? '',
    );
    if (title.isEmpty) {
      title = cleanText(
        doc.querySelector('meta[property="og:title"]')?.attributes['content'] ??
            '',
      );
    }
    if (title.isEmpty) title = mangaId;

    final dom.Element? coverEl = doc.querySelector(
      '.lh-poster img, .manga-cover img, .thumb img, .summary_image img',
    );
    final String cover = resolveUrl(
      _baseUrl,
      _attr(coverEl, const <String>[
            'data-src',
            'data-lazy-src',
            'data-original',
            'src',
          ]) ??
          doc
                  .querySelector('meta[property="og:image"]')
                  ?.attributes['content'] ??
          '',
    );

    final String description = cleanText(
      doc.querySelector('.lh-story-content, .m-desc, .entry-content')?.text ??
          doc.querySelector('meta[name="description"]')?.attributes['content'] ??
          '',
    );

    final List<String> genres = <String>[];
    for (final dom.Element a in doc.querySelectorAll(
      '.lh-genre-tag, .genre-tag, .mgen a, .genres a',
    )) {
      final String name = cleanText(a.text);
      if (name.isNotEmpty && !genres.contains(name)) genres.add(name);
    }

    String author = '';
    for (final dom.Element a in doc.querySelectorAll(
      '.lh-author a, .m-author a, .author a',
    )) {
      final String name = cleanText(a.text);
      if (name.isNotEmpty) {
        author = name;
        break;
      }
    }

    String statusText = cleanText(
      doc.querySelector('.lh-status, .m-status, .status')?.text ?? '',
    );
    statusText = statusText.replaceFirst(
      RegExp(r'^(status|الحالة)\\s*:?\\s*', caseSensitive: false),
      '',
    );

    final List<MangaChapter> chapters = _parseChapters(mangaId, doc);

    final MangaDetails details = MangaDetails(
      id: mangaId,
      title: title,
      alternativeTitle: '',
      coverUrl: cover,
      backgroundUrl: cover,
      rating: 0,
      releaseYear: 0,
      status: parseStatus(statusText) ?? MangaStatus.ongoing,
      genres: genres,
      description: description,
      author: author,
      artist: '',
      publisher: '',
      chapters: chapters,
    );
    return (details: details, doc: doc);
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    return (await _loadDetails(mangaId)).details;
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final MangaDetails details = (await _loadDetails(mangaId)).details;
    double? latest;
    DateTime? newest;
    for (final MangaChapter chapter in details.chapters) {
      if (latest == null || chapter.number > latest) latest = chapter.number;
      final DateTime? date = chapter.publishedAt;
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    return MangaMeta(
      id: mangaId,
      title: details.title,
      coverUrl: details.coverUrl.isEmpty ? null : details.coverUrl,
      genres: details.genres,
      status: details.status,
      rating: 0,
      releaseYear: details.releaseYear > 0 ? details.releaseYear : null,
      chapterCount: details.chapters.isEmpty ? null : details.chapters.length,
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    return (await _loadDetails(mangaId)).details.chapters;
  }

  @override
  Future<List<double>> getChapters(String mangaId) async {
    final List<MangaChapter> chapters = await fetchChapters(mangaId);
    return chapters
        .map((MangaChapter chapter) => chapter.number)
        .toList(growable: false);
  }

  // =============================== Reader ===============================

  List<String> _extractTsReader(String html) {
    final RegExpMatch? match = RegExp(
      r'ts_reader\\.(?:run|init)\\s*\\(\\s*(\\{[\\s\\S]*?\\})\\s*\\)\\s*;?',
    ).firstMatch(html);
    if (match == null) return const <String>[];
    try {
      final Object? decoded = jsonDecode(match.group(1)!);
      final Map<String, Object?>? root = asMap(decoded);
      if (root == null) return const <String>[];
      final List<Object?> sources =
          asList(root['sources']).isNotEmpty
              ? asList(root['sources'])
              : asList(root['sorces']);
      final List<String> result = <String>[];
      for (final Object? source in sources) {
        final List<Object?> images = asList(asMap(source)?['images']);
        for (final Object? image in images) {
          final String url = asString(image).trim();
          if (url.isNotEmpty && !result.contains(url)) result.add(url);
        }
        if (result.isNotEmpty) break;
      }
      return result;
    } on Object {
      return const <String>[];
    }
  }

  @override
  Future<List<ReaderPage>> getPages(
    String mangaId,
    double chapterNumber,
  ) async {
    final String key = '$mangaId|${chapterNumber.toStringAsFixed(3)}';
    String? chapterUrl = _chapterUrls[key];
    if (chapterUrl == null) {
      await fetchChapters(mangaId);
      chapterUrl = _chapterUrls[key];
    }
    if (chapterUrl == null) {
      throw const SourceException('Chapter not found');
    }
    final String html = await _getHtml(chapterUrl);
    final dom.Document doc = html_parser.parse(html);
    final List<String> urls = <String>[];
    void addUrl(String raw) {
      final String value = raw.trim();
      if (value.isEmpty) return;
      final String lower = value.toLowerCase();
      if (lower.startsWith('data:') ||
          lower.contains('readerarea.svg') ||
          lower.contains('blank.gif')) {
        return;
      }
      final String url = resolveUrl(_baseUrl, value);
      if (url.isEmpty || urls.contains(url)) return;
      urls.add(url);
    }

    for (final String url in _extractTsReader(html)) {
      addUrl(url);
    }
    if (urls.isEmpty) {
      for (final dom.Element img in doc.querySelectorAll(
        '#readerarea img, .reading-content img, .page-break img',
      )) {
        final String? value = _attr(img, const <String>[
          'data-src',
          'data-lazy-src',
          'data-original',
          'src',
        ]);
        if (value != null) addUrl(value);
      }
    }
    if (urls.isEmpty) {
      for (final dom.Element noScript in doc.querySelectorAll('noscript')) {
        for (final RegExpMatch match in RegExp(
          "<img[^>]+src=[\"']([^\"']+)[\"']",
          caseSensitive: false,
        ).allMatches(noScript.text)) {
          addUrl(match.group(1)!);
        }
      }
    }
    if (urls.isEmpty) {
      throw const SourceException('No pages found');
    }
    return <ReaderPage>[
      for (final String url in urls)
        ReaderPage(url: url, width: null, height: null, headers: imageHeaders),
    ];
  }
}
