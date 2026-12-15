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

/// Hizo Manga (hizomanga.net), WordPress Madara scraper.
class HizoMangaSource implements MangaSource {
  HizoMangaSource({SourceHttp? http}) : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'hizomanga',
    name: 'Hizo Manga',
    logoAsset: 'assets/sources/hizomanga.png',
    homepage: 'https://hizomanga.net',
    language: 'ar',
  );

  static const String _baseUrl = 'https://hizomanga.net';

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
    const String selector =
        '.page-listing-item .row > div, .page-item-detail, '
        '.c-tabs-item__content, .post-title';
    for (final dom.Element card in doc.querySelectorAll(selector)) {
      final dom.Element? link =
          card.querySelector('.post-title a') ??
          card.querySelector('h3 a') ??
          card.querySelector('h2 a') ??
          card.querySelector('a[href*="/manga/"]') ??
          card.querySelector('a[href*="/series/"]') ??
          (card.localName == 'a' ? card : null);
      final String href = (link?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final String slug = safeIdFromUrl(href);
      if (slug.isEmpty || !seen.add(slug)) continue;
      final String cardClass = card.className.toLowerCase();
      if (cardClass.contains('novel')) continue;
      final dom.Element? img = card.querySelector(
        '.item-thumb img, .summary_image img, .c-image-hover img, img',
      );
      final String title = cleanText(
        link?.text ?? img?.attributes['alt'] ?? '',
      );
      if (title.isEmpty) continue;
      double latest = 0;
      for (final dom.Element chapter in card.querySelectorAll(
        '.chapter-item a, .list-chapter a',
      )) {
        final double? number = parseChapterNumber(chapter.text);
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
        ? '$_baseUrl/releases/'
        : '$_baseUrl/releases/page/$safePage/';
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
    final Uri uri = Uri.parse('$_baseUrl/').replace(
      queryParameters: <String, String>{
        's': term,
        'post_type': 'wp-manga',
        if (page > 1) 'paged': '$page',
      },
    );
    final String html = await _getHtml(uri.toString());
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

  List<MangaChapter> _parseChapters(
    String mangaId,
    String html, {
    required bool fromAjax,
  }) {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    if (fromAjax) {
      final dom.Document doc = html_parser.parse(html);
      for (final dom.Element li in doc.querySelectorAll(
        '.wp-manga-chapter, li',
      )) {
        final dom.Element? a = li.querySelector('a[href]');
        final String href = (a?.attributes['href'] ?? '').trim();
        if (href.isEmpty) continue;
        final double? number =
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
          li.querySelector('.chapter-release-date, .chapterdate, .date')?.text ??
              '',
        );
        byNumber.putIfAbsent(
          number.toStringAsFixed(3),
          () => MangaChapter(
            number: number,
            title: cleanTitle.isEmpty || cleanTitle == label
                ? null
                : cleanTitle,
            publishedAt: date,
          ),
        );
      }
      return byNumber.values.toList()
        ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
    }
    final dom.Document doc = html_parser.parse(html);
    for (final dom.Element li in doc.querySelectorAll(
      '.wp-manga-chapter, #chapterlist li, .eplister li',
    )) {
      final dom.Element? a = li.querySelector('a[href]');
      final String href = (a?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final double? number = parseChapterNumber(a?.text ?? '');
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
        li.querySelector('.chapter-release-date, .chapterdate, .date')?.text ??
            '',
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
      doc.querySelector('.post-title h1, .post-title h2, h1.entry-title')
              ?.text ??
          '',
    );
    if (title.isEmpty) {
      title = cleanText(
        doc.querySelector('meta[property="og:title"]')?.attributes['content'] ??
            '',
      );
    }
    if (title.isEmpty) title = mangaId;

    final dom.Element? coverEl = doc.querySelector(
      '.summary_image img, .main-info .summary_image img, .thumb img',
    );
    String cover = resolveUrl(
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

    String description = '';
    final List<String> paragraphs = <String>[];
    for (final dom.Element p in doc.querySelectorAll(
      '.summary__content p, .description-summary p, .manga-excerpt .excerpt-content',
    )) {
      final String text = cleanText(p.text);
      if (text.isNotEmpty && !paragraphs.contains(text)) paragraphs.add(text);
    }
    description = paragraphs.join('\n').trim();

    final List<String> genres = <String>[];
    for (final dom.Element a in doc.querySelectorAll('.genres-content a')) {
      final String name = cleanText(a.text);
      if (name.isNotEmpty && !genres.contains(name)) genres.add(name);
    }

    String author = '';
    final List<String> authors = <String>[];
    for (final dom.Element el in doc.querySelectorAll(
      '.author-content a, .manga-authors a',
    )) {
      final String name = cleanText(el.text);
      if (name.isNotEmpty && !authors.contains(name)) authors.add(name);
    }
    author = authors.join(', ');

    String statusText = cleanText(
      doc.querySelector('.post-content_item .summary-content') != null
          ? doc
                .querySelectorAll('.post-content_item')
                .where(
                  (dom.Element e) => cleanText(e.text).contains('الحالة') ||
                      cleanText(e.text).toLowerCase().contains('status'),
                )
                .map((dom.Element e) => e.querySelector('.summary-content')?.text ?? '')
                .join(' ')
          : '',
    );
    if (statusText.startsWith('الحالة') || statusText.toLowerCase().startsWith('status')) {
      statusText = statusText.replaceFirst(
        RegExp(r'^(الحالة|status)\\s*:?\\s*', caseSensitive: false),
        '',
      );
    }

    List<MangaChapter> chapters = const <MangaChapter>[];
    String? chaptersHtml;
    try {
      final response = await _http.postJson(
        Uri.parse('${page.url}ajax/chapters/'),
        '',
        headers: <String, String>{
          ..._headers,
          'X-Requested-With': 'XMLHttpRequest',
          'Accept': 'text/html, */*; q=0.01',
        },
      );
      if (response.statusCode == 200) {
        chaptersHtml = utf8.decode(response.bodyBytes, allowMalformed: true);
      }
    } on Object {
      chaptersHtml = null;
    }
    if (chaptersHtml != null && chaptersHtml.contains('/chapter')) {
      chapters = _parseChapters(mangaId, chaptersHtml, fromAjax: true);
    }
    if (chapters.isEmpty) {
      chapters = _parseChapters(mangaId, page.html, fromAjax: false);
    }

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

    for (final dom.Element img in doc.querySelectorAll(
      '.reading-content img, .page-break img, #readerarea img, .wp-manga-chapter-img',
    )) {
      final String? value = _attr(img, const <String>[
        'data-src',
        'data-lazy-src',
        'data-original',
        'src',
      ]);
      if (value != null) addUrl(value);
    }
    if (urls.isEmpty) {
      for (final dom.Element noScript in doc.querySelectorAll('noscript')) {
        final String raw = noScript.text;
        for (final RegExpMatch match in RegExp(
          "<img[^>]+src=[\"']([^\"']+)[\"']",
          caseSensitive: false,
        ).allMatches(raw)) {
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
