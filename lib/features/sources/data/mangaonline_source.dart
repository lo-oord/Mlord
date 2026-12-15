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

/// Manga Online (manonga.online). HTML scraping source.
class MangaOnlineSource implements MangaSource {
  MangaOnlineSource({SourceHttp? http})
    : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'mangaonline',
    name: 'Manga Online',
    logoAsset: 'assets/sources/mangaonline.png',
    homepage: 'https://manonga.online',
    language: 'ar',
  );

  static const String _baseUrl = 'https://manonga.online';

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

  Future<String> _getHtml(String url, {Map<String, String>? headers}) async {
    final response = await _http.get(
      Uri.parse(url),
      headers: headers ?? _headers,
    );
    if (response.statusCode != 200) {
      throw SourceException('HTTP ${response.statusCode}');
    }
    return utf8.decode(response.bodyBytes, allowMalformed: true);
  }

  String? _attr(dom.Element? el, List<String> names) {
    if (el == null) return null;
    for (final String name in names) {
      final String value = (el.attributes[name] ?? '').trim();
      if (value.isEmpty) continue;
      final String lower = value.toLowerCase();
      if (lower.startsWith('data:') ||
          lower.contains('readerarea.svg') ||
          lower.contains('blank.gif')) {
        continue;
      }
      return value;
    }
    return null;
  }

  // ============================== Catalogue ==============================

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final int safePage = page < 1 ? 1 : page;
    final Uri uri = Uri.parse('$_baseUrl/manga-list').replace(
      queryParameters: <String, String>{'page': '$safePage'},
    );
    final String html = await _getHtml(uri.toString());
    final dom.Document doc = html_parser.parse(html);
    final List<Manga> result = <Manga>[];
    final Set<String> seen = <String>{};
    for (final dom.Element card in doc.querySelectorAll(
      'div.chapter-container',
    )) {
      final dom.Element? link =
          card.querySelector('a.thumbnail') ??
          card.querySelector('a[href*="/manga/"]');
      final String href = (link?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final String slug = safeIdFromUrl(href);
      if (slug.isEmpty || !seen.add(slug)) continue;
      final dom.Element? img = card.querySelector('img');
      final String title = cleanText(
        card.querySelector('a.chart-title')?.text ??
            img?.attributes['alt'] ??
            '',
      ).replaceFirst(RegExp(r'\s*مانجا\s*$'), '').trim();
      if (title.isEmpty) continue;
      double latest = 0;
      final RegExp chapterLink = RegExp(
        '/manga/${RegExp.escape(slug)}/(\\d+(?:\\.\\d+)?)',
      );
      for (final dom.Element a in card.querySelectorAll('a[href]')) {
        final String linkHref = a.attributes['href'] ?? '';
        final RegExpMatch? match = chapterLink.firstMatch(linkHref);
        if (match == null) continue;
        final double? number = double.tryParse(match.group(1)!);
        if (number != null && number > latest) latest = number;
      }
      result.add(
        _tag(
          Manga(
            id: slug,
            title: title,
            coverUrl: resolveUrl(
              _baseUrl,
              _attr(img, const <String>['data-src', 'src']) ?? '',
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
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    final String term = query.trim();
    if (term.isEmpty) return const <Manga>[];
    final Uri uri = Uri.parse('$_baseUrl/search').replace(
      queryParameters: <String, String>{'query': term},
    );
    final Map<String, Object?> json = await _http.getJson(
      uri,
      headers: sourceHeaders(referer: '$_baseUrl/', xhr: true),
    );
    final List<Manga> all = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Object? entry in asList(json['suggestions'])) {
      final Map<String, Object?>? item = asMap(entry);
      if (item == null) continue;
      final String id = asString(item['data']).trim();
      final String title = cleanText(asString(item['value']));
      if (id.isEmpty || title.isEmpty || !seen.add(id)) continue;
      all.add(
        _tag(
          Manga(
            id: id,
            title: title,
            coverUrl: '',
            genres: const <String>[],
            latestChapter: 0,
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
    final int safeOffset = offset < 0 ? 0 : offset;
    final int safeLimit = limit.clamp(1, 100);
    return all.skip(safeOffset).take(safeLimit).toList(growable: false);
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

  Future<({MangaDetails details, dom.Document doc})> _loadDetails(
    String mangaId,
  ) async {
    final String url = '$_baseUrl/manga/$mangaId';
    final String html = await _getHtml(url);
    final dom.Document doc = html_parser.parse(html);

    String title = cleanText(doc.querySelector('div.panel-heading')?.text ?? '');
    if (title.isEmpty) {
      title = cleanText(
        doc.querySelector('meta[property="og:title"]')?.attributes['content'] ??
            '',
      );
    }
    if (title.isEmpty) title = mangaId;
    title = title.replaceFirst(RegExp(r'\s*\|\s*مانجا.*$'), '').trim();
    if (title.isEmpty) title = mangaId;

    final dom.Element? coverEl = doc.querySelector('div.boxed img');
    String cover = resolveUrl(
      _baseUrl,
      _attr(coverEl, const <String>['data-src', 'src']) ??
          doc
                  .querySelector('meta[property="og:image"]')
                  ?.attributes['content'] ??
          '',
    );

    String description = cleanText(
      doc.querySelector('meta[name="description"]')?.attributes['content'] ??
          '',
    );
    if (description.isEmpty) {
      description = cleanText(
        doc.querySelector('div.panel-body .well, div.description-summary')
                ?.text ??
            '',
      );
    }

    final List<String> genres = <String>[];
    for (final dom.Element a in doc.querySelectorAll(
      'a[href*="/manga-list/category/"]',
    )) {
      final String name = cleanText(a.text);
      if (name.isNotEmpty && !genres.contains(name)) genres.add(name);
    }

    String author = '';
    final dom.Element? authorEl = doc.querySelector(
      'a[href*="/manga-list/author/"]',
    );
    if (authorEl != null) author = cleanText(authorEl.text);

    String statusText = cleanText(doc.querySelector('span.label')?.text ?? '');
    if (statusText.isEmpty) {
      for (final dom.Element h3 in doc.querySelectorAll('h3')) {
        final String text = cleanText(h3.text);
        if (text.contains('الحالة')) {
          statusText = text.replaceFirst(RegExp(r'^.*الحالة\\s*:?\\s*'), '');
          break;
        }
      }
    }

    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final dom.Element li in doc.querySelectorAll('ul.chapters li')) {
      final dom.Element? a =
          li.querySelector('h5 a') ?? li.querySelector('a[href]');
      final String href = (a?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final double? number = parseChapterNumber(a?.text ?? '');
      if (number == null) continue;
      final String chapterUrl = resolveUrl(_baseUrl, href);
      _chapterUrls['$mangaId|${number.toStringAsFixed(3)}'] = chapterUrl;
      final String rawTitle = cleanText(a?.text ?? '');
      final String label = chapterNumberText(number);
      String chapterTitle = rawTitle
          .replaceFirst(RegExp(r'^[0-9٠-٩.]+\\s*[:\\-–]?\\s*'), '')
          .trim();
      if (chapterTitle == label ||
          chapterTitle == 'Chapter $label' ||
          chapterTitle == 'الفصل $label') {
        chapterTitle = '';
      }
      final DateTime? date = parseLooseDate(
        li.querySelector('.date-chapter-title-rtl')?.text ?? '',
      );
      byNumber.putIfAbsent(
        number.toStringAsFixed(3),
        () => MangaChapter(
          number: number,
          title: chapterTitle.isEmpty ? null : chapterTitle,
          publishedAt: date,
        ),
      );
    }
    final List<MangaChapter> chapters = byNumber.values.toList()
      ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));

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
    final data = await _loadDetails(mangaId);
    return data.details;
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
    chapterUrl ??= '$_baseUrl/manga/$mangaId/${chapterNumberText(chapterNumber)}';
    final String html = await _getHtml(chapterUrl);
    final dom.Document doc = html_parser.parse(html);
    final List<String> urls = <String>[];
    for (final dom.Element img in doc.querySelectorAll(
      'div.viewer-cnt img, div#all img',
    )) {
      final String raw =
          (_attr(img, const <String>['data-src', 'src']) ?? '').trim();
      if (raw.isEmpty) continue;
      final String url = resolveUrl(_baseUrl, raw);
      if (url.isEmpty || urls.contains(url)) continue;
      urls.add(url);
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
