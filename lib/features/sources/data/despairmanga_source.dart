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

/// Despair Manga (despair-world.com), HTML scraper.
class DespairMangaSource implements MangaSource {
  DespairMangaSource({SourceHttp? http})
    : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'despairmanga',
    name: 'Despair Manga',
    logoAsset: 'assets/sources/despairmanga.png',
    homepage: 'https://despair-world.com',
    language: 'ar',
  );

  static const String _baseUrl = 'https://despair-world.com';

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
    for (final dom.Element card in doc.querySelectorAll('.bs.styletere')) {
      final dom.Element? link =
          card.querySelector('a[href*="/manga/"]') ?? card.querySelector('a[href]');
      final String href = (link?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final String slug = safeIdFromUrl(href);
      if (slug.isEmpty || !seen.add(slug)) continue;
      final dom.Element? img = card.querySelector('.limit img, .thumb img, img');
      final String title = cleanText(
        card.querySelector('.bigor .tt, .tt')?.text ??
            img?.attributes['alt'] ??
            '',
      );
      if (title.isEmpty) continue;
      double latest = 0;
      for (final dom.Element ch in card.querySelectorAll('.epxs, .chapter-item')) {
        final double? number = parseChapterNumber(ch.text);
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
        ? '$_baseUrl/all-manga/'
        : '$_baseUrl/all-manga/page/$safePage/';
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
    final String url =
        '$_baseUrl/page/$page/?s=${Uri.encodeQueryComponent(term)}';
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

  List<MangaChapter> _parseChapters(String mangaId, dom.Document doc) {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final dom.Element li in doc.querySelectorAll('#chapterlist li')) {
      final dom.Element? a = li.querySelector('a[href]');
      final String href = (a?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final double? number =
          parseChapterNumber(a?.attributes['data-num']) ??
          parseChapterNumber(a?.text ?? '') ??
          parseChapterNumber(safeIdFromUrl(href).replaceAll('-', ' '));
      if (number == null) continue;
      _chapterUrls['$mangaId|${number.toStringAsFixed(3)}'] =
          resolveUrl(_baseUrl, href);
      final String rawTitle = cleanText(a?.text ?? '');
      final String label = chapterNumberText(number);
      final String cleanTitle = rawTitle
          .replaceFirst(
            RegExp(
              r'^(chapter|ch\\.?|الفصل|فصل)\\s*[0-9٠-٩.]+\\s*[:\\-–]?\\s*',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      final DateTime? date = parseLooseDate(
        li.querySelector('.chapter-date, .date, .chapter-release-date')?.text ??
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
    final String url = '$_baseUrl/manga/$mangaId/';
    final String html = await _getHtml(url);
    final dom.Document doc = html_parser.parse(html);

    String title = cleanText(doc.querySelector('h1.entry-title')?.text ?? '');
    if (title.isEmpty) {
      title = cleanText(
        doc.querySelector('meta[property="og:title"]')?.attributes['content'] ??
            '',
      );
    }
    if (title.isEmpty) title = mangaId;

    final dom.Element? coverEl = doc.querySelector('.thumb img, .summary_image img');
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

    String description = '';
    final List<String> paragraphs = <String>[];
    for (final dom.Element p in doc.querySelectorAll(
      '.entry-content-single p, .entry-content p',
    )) {
      final String text = cleanText(p.text).replaceAll('متابعة قراءة', '').trim();
      if (text.isNotEmpty && !paragraphs.contains(text)) paragraphs.add(text);
    }
    description = paragraphs.join('\n').trim();

    final List<String> genres = <String>[];
    for (final dom.Element a in doc.querySelectorAll('span.mgen a')) {
      final String name = cleanText(a.text);
      if (name.isNotEmpty && !genres.contains(name)) genres.add(name);
    }

    String author = '';
    for (final dom.Element a in doc.querySelectorAll('span.mgen a[href*="/author/"], .author a')) {
      final String name = cleanText(a.text);
      if (name.isNotEmpty) {
        author = name;
        break;
      }
    }

    String statusText = '';
    for (final dom.Element span in doc.querySelectorAll('span.mgen')) {
      final String text = cleanText(span.text);
      if (parseStatus(text) != null) {
        statusText = text;
        break;
      }
    }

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
        '#readerarea img[data-index], #readerarea img',
      )) {
        final String? value = _attr(img, const <String>[
          'data-src',
          'data-lazy-src',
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
