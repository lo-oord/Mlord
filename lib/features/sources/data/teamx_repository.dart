import 'dart:math' as math;

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../latest/domain/manga_meta.dart';
import '../../../core/utils/format.dart';
import '../../latest/domain/manga_repository.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../manga_details/domain/manga_details_repository.dart';
import '../../reader/domain/reader_page.dart';
import '../../reader/domain/reader_repository.dart';
import '../domain/source_exception.dart';

/// Team X (fareeqx.com) read straight from the public pages.
///
/// The site has no JSON API, so every call parses HTML once and keeps the
/// result in memory for the rest of the session.
class TeamXRepository
    implements MangaRepository, MangaDetailsRepository, ReaderRepository {
  TeamXRepository({http.Client? client, this.baseUrl = 'https://fareeqx.com'})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  /// Headers every request of this source uses.
  static const Map<String, String> headers = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,'
        'image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'ar,en-US;q=0.9,en;q=0.8',
    'Referer': 'https://fareeqx.com/',
  };

  static const Duration _timeout = Duration(seconds: 30);
  static const int _seriesPageSize = 10;

  final Map<String, MangaDetails> _details = <String, MangaDetails>{};
  final Map<String, String> _chapterPaths = <String, String>{};

  void close() => _client.close();

  // ============================== Network ==============================

  Future<dom.Document> _document(Uri uri) async {
    http.Response? response;
    Object? lastError;
    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        response = await _client.get(uri, headers: headers).timeout(_timeout);
        if (response.statusCode < 500) break;
      } on Object catch (error) {
        lastError = error;
      }
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
      }
    }
    if (response == null) {
      throw SourceException('$lastError');
    }
    if (response.statusCode != 200) {
      throw SourceException('HTTP ${response.statusCode}');
    }
    // The pages declare UTF-8 but some servers omit the header, so decode the
    // bytes ourselves to keep the Arabic text intact.
    return html_parser.parse(response.bodyBytes);
  }

  Future<dom.Document> _page(String path) =>
      _document(Uri.parse('$baseUrl$path'));

  Uri _query(String path, Map<String, String> parameters) {
    return Uri.parse('$baseUrl$path').replace(
      queryParameters: <String, String>{
        for (final MapEntry<String, String> entry in parameters.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value,
      },
    );
  }

  // ============================== Catalogue ==============================

  /// Returns the site's "آخر الفصول" block in the server's own order.
  ///
  /// Diagnosis of the live site: the block is not chronological by chapter
  /// date and the site exposes no order parameter (`sort`, `order`, `m_orderby`
  /// and similar values return the same page, and the same is true for
  /// `/series`). The server order is kept exactly as parsed; the app never
  /// sorts the list. A true newest-update order needs a server endpoint or
  /// order parameter that fareeqx does not currently provide.
  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final int safePage = page < 1 ? 1 : page;
    final dom.Document document = await _page('/?page=$safePage');
    final List<Manga> items = <Manga>[];
    final Set<String> seen = <String>{};
    for (final dom.Element box in document.querySelectorAll(
      'div.last-chapter div.box',
    )) {
      final Manga? manga = _parseLatestBox(box);
      if (manga == null || !seen.add(manga.id)) continue;
      items.add(manga);
    }
    return items;
  }

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    final String term = query.trim();
    if (term.isNotEmpty) {
      final dom.Document document = await _document(
        _query('/search', <String, String>{'keyword': term}),
      );
      final List<Manga> results = <Manga>[];
      final Set<String> seen = <String>{};
      for (final dom.Element card in document.querySelectorAll(
        'div.tx-grid a.tx-card',
      )) {
        final Manga? manga = _parseSearchCard(card);
        if (manga != null && seen.add(manga.id)) results.add(manga);
      }
      if (filter.sort == MangaSort.title) {
        results.sort((Manga a, Manga b) => a.title.compareTo(b.title));
      }
      if (offset >= results.length) return const <Manga>[];
      return results.skip(offset).take(limit).toList(growable: false);
    }

    final int page = (offset ~/ limit) + 1;
    final List<Manga> results = await _seriesPage(page: page, filter: filter);
    return results.take(limit).toList(growable: false);
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final int pages = (limit / _seriesPageSize).ceil().clamp(1, 5);
    final List<Manga> items = <Manga>[];
    for (int page = 1; page <= pages && items.length < limit; page++) {
      items.addAll(await _seriesPage(page: page, filter: const MangaFilter()));
    }
    return items.take(limit).toList(growable: false);
  }

  @override
  Future<Manga?> fetchRandom() async {
    final dom.Document first = await _page('/series');
    final int last = _lastPage(first);
    final int page = 1 + math.Random().nextInt(math.max(1, last));
    final List<Manga> items = page == 1
        ? _parseSeriesList(first)
        : _parseSeriesList(await _page('/series?page=$page'));
    if (items.isEmpty) return null;
    return items[math.Random().nextInt(items.length)];
  }

  @override
  Future<MangaFacets> fetchFacets() async {
    final dom.Document document = await _page('/series');
    final List<String> genres = <String>[];
    for (final dom.Element option in document.querySelectorAll(
      '#select_genre option',
    )) {
      final String value = option.attributes['value'] ?? '';
      final String label = option.text.trim();
      if (value.isEmpty || label.isEmpty) continue;
      genres.add(label);
    }
    return MangaFacets(genres: genres, years: const <int>[]);
  }

  Future<List<Manga>> _seriesPage({
    required int page,
    required MangaFilter filter,
  }) async {
    final String genre = filter.genres.isEmpty ? '' : filter.genres.first;
    final String status = _statusValue(filter.status);
    final Uri uri = _query('/series', <String, String>{
      'genre': genre,
      'status': status,
      if (page > 1) 'page': '$page',
    });
    return _parseSeriesList(await _document(uri));
  }

  List<Manga> _parseSeriesList(dom.Document document) {
    final List<Manga> items = <Manga>[];
    final Set<String> seen = <String>{};
    for (final dom.Element card in document.querySelectorAll(
      'div.listupd div.bsx',
    )) {
      final dom.Element? link = card.querySelector('a');
      final String href = link?.attributes['href'] ?? '';
      if (href.isEmpty) continue;
      final String id = _slug(href);
      if (id.isEmpty || !seen.add(id)) continue;
      final String title = link?.attributes['title']?.trim() ?? '';
      if (title.isEmpty) continue;
      final dom.Element? image = card.querySelector('img');
      final String type = card.querySelector('span.type')?.text.trim() ?? '';
      items.add(
        Manga(
          id: id,
          title: title,
          coverUrl: _cleanUrl(
            image?.attributes['data-src'] ?? image?.attributes['src'] ?? '',
          ),
          genres: <String>[if (type.isNotEmpty) type],
          latestChapter: 0,
          updatedAt: null,
          isNew: false,
          description: '',
          releaseYear: null,
          rating: 0,
          status: _statusFrom(card.querySelector('span.status')?.text.trim()),
        ),
      );
    }
    return items;
  }

  Manga? _parseLatestBox(dom.Element box) {
    final dom.Element? link = box.querySelector('div.info a');
    if (link == null) return null;
    final String id = _slug(link.attributes['href'] ?? '');
    if (id.isEmpty) return null;
    final String title =
        link.querySelector('h3')?.text.trim() ??
        link.attributes['title']?.trim() ??
        '';
    if (title.isEmpty) return null;
    final dom.Element? image = box.querySelector('div.imgu img');
    final dom.Element? chapterLink = _readableChapterLink(box);
    final String chapterText = chapterLink?.text.trim() ?? '';
    final DateTime? updatedAt = _parseDateAttribute(
      box.querySelector('time')?.attributes['datetime'] ??
          box.attributes['data-date'] ??
          chapterLink?.attributes['data-date'],
    );
    return Manga(
      id: id,
      title: title,
      coverUrl: _cleanUrl(
        image?.attributes['src'] ?? image?.attributes['data-src'] ?? '',
      ),
      genres: const <String>[],
      latestChapter: double.tryParse(_numberIn(chapterText) ?? '') ?? 0,
      updatedAt: updatedAt,
      isNew: chapterLink?.classes.contains('new') ?? false,
      description: '',
      releaseYear: null,
      rating: 0,
      status: null,
    );
  }

  Manga? _parseSearchCard(dom.Element card) {
    final String id = _slug(card.attributes['href'] ?? '');
    if (id.isEmpty) return null;
    final String title =
        card.querySelector('h3')?.text.trim() ??
        card.attributes['title']?.trim() ??
        '';
    if (title.isEmpty) return null;
    final dom.Element? image = card.querySelector('img');
    final String badge = card.querySelector('.tx-badge')?.text.trim() ?? '';
    final String type = card.querySelector('.tx-type')?.text.trim() ?? '';
    final int chapterCount =
        int.tryParse(RegExp(r'[0-9]+').firstMatch(badge)?.group(0) ?? '') ?? 0;
    return Manga(
      id: id,
      title: _cleanText(title),
      coverUrl: _cleanUrl(
        image?.attributes['src'] ?? image?.attributes['data-src'] ?? '',
      ),
      genres: <String>[if (type.isNotEmpty) _cleanText(type)],
      latestChapter: 0,
      chapterCount: chapterCount,
      updatedAt: null,
      isNew: false,
      description: '',
      releaseYear: null,
      rating: 0,
      status: null,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final String path = '/series/$mangaId';
    final dom.Document document = await _page(path);
    final List<MangaChapter> visible = _parseChapterCards(
      document,
      mangaId,
    ).toList(growable: false);
    final String coverUrl = _cleanUrl(
      document.querySelector('div.text-right img')?.attributes['src'] ?? '',
    );
    DateTime? newest;
    double? latest;
    for (final MangaChapter chapter in visible) {
      final DateTime? date = chapter.publishedAt;
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
      if (latest == null || chapter.number > latest) {
        latest = chapter.number;
      }
    }
    final int pages = _lastPage(document);
    return MangaMeta(
      id: mangaId,
      title: _cleanText(
        document.querySelector('div.author-info-title h1')?.text ?? '',
      ),
      coverUrl: coverUrl.isEmpty ? null : coverUrl,
      genres: _genres(document),
      status: _statusFrom(_infoValue(document, 'الحالة')),
      rating: _rating(document),
      chapterCount: pages <= 1 && visible.isNotEmpty ? visible.length : null,
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  // ============================== Details ==============================

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final MangaDetails? cached = _details[mangaId];
    if (cached != null) return cached;

    final String path = '/series/$mangaId';
    final dom.Document document = await _page(path);
    final List<MangaChapter> chapters = await _fetchChapters(
      document,
      path,
      mangaId,
    );
    final MangaDetails details = _parseDetails(document, mangaId, chapters);
    _details[mangaId] = details;
    return details;
  }

  MangaDetails _parseDetails(
    dom.Document document,
    String mangaId,
    List<MangaChapter> chapters,
  ) {
    final String title =
        document.querySelector('div.author-info-title h1')?.text.trim() ??
        document
            .querySelector('meta[property="og:title"]')
            ?.attributes['content']
            ?.trim() ??
        mangaId;
    final dom.Element? cover = document.querySelector('div.text-right img');
    final String coverUrl = _cleanUrl(cover?.attributes['src'] ?? '');
    final String description = _cleanText(
      document.querySelector('div.review-content')?.text ?? '',
    );
    final List<String> genres = _genres(document);

    final String author = _known(_infoValue(document, 'المؤلف') ?? '');
    final String artist = _known(_infoValue(document, 'الرسام') ?? '');
    final String publisher = _known(_infoValue(document, 'الناشر') ?? '');
    final double rating = _rating(document);
    final DateTime? firstDate = chapters.isEmpty
        ? null
        : chapters.first.publishedAt;

    return MangaDetails(
      id: mangaId,
      title: title,
      alternativeTitle: _cleanText(_infoValue(document, 'الاسم البديل') ?? ''),
      coverUrl: coverUrl,
      backgroundUrl: coverUrl,
      rating: rating,
      releaseYear: firstDate?.year ?? 0,
      status:
          _statusFrom(_infoValue(document, 'الحالة')) ?? MangaStatus.ongoing,
      genres: genres,
      description: description,
      author: _known(author),
      artist: _known(artist),
      publisher: publisher,
      chapters: chapters,
    );
  }

  Future<List<MangaChapter>> _fetchChapters(
    dom.Document first,
    String path,
    String mangaId,
  ) async {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    void collect(dom.Document document) {
      for (final MangaChapter chapter in _parseChapterCards(
        document,
        mangaId,
      )) {
        byNumber.putIfAbsent(_chapterKey(chapter.number), () => chapter);
      }
    }

    collect(first);
    final int pages = _lastPage(first);
    for (int start = 2; start <= pages; start += 4) {
      final List<Future<dom.Document>> batch = <Future<dom.Document>>[
        for (int page = start; page < start + 4 && page <= pages; page++)
          _page('$path?page=$page'),
      ];
      for (final dom.Document document in await Future.wait(batch)) {
        collect(document);
      }
    }

    return byNumber.values.toList()
      ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
  }

  Iterable<MangaChapter> _parseChapterCards(
    dom.Document document,
    String mangaId,
  ) sync* {
    for (final dom.Element card in document.querySelectorAll(
      'div.chapter-card',
    )) {
      if (card.querySelector('span.locked') != null) continue;
      final String raw = card.attributes['data-number'] ?? '';
      final double? number = double.tryParse(raw);
      if (number == null) continue;
      final String href = card.querySelector('a')?.attributes['href'] ?? '';
      if (href.isEmpty) continue;
      final DateTime? publishedAt = _parseDateAttribute(
        card.attributes['data-date'],
      );
      final String title =
          card
              .querySelector('div.chapter-info div.chapter-title')
              ?.text
              .trim() ??
          '';
      final bool redundant =
          title.isEmpty ||
          title == raw ||
          title == 'الفصل $raw' ||
          title == 'الفصل رقم $raw';
      _chapterPaths['$mangaId:$number'] = _path(href);
      yield MangaChapter(
        number: number,
        title: redundant ? null : _cleanText(title),
        publishedAt: publishedAt,
      );
    }
  }

  // =============================== Reader ===============================

  /// Fresh chapter list, used by the new-chapter checks. It does not read or
  /// fill the details cache, so a new release appears without a restart.
  Future<List<MangaChapter>> fetchChaptersFresh(String mangaId) async {
    final String path = '/series/$mangaId';
    final dom.Document document = await _page(path);
    return _fetchChapters(document, path, mangaId);
  }

  @override
  Future<List<double>> getChapters(String mangaId) async {
    final MangaDetails details = await fetchDetails(mangaId);
    return details.chapters
        .map((MangaChapter chapter) => chapter.number)
        .toList(growable: false)
      ..sort();
  }

  static const Duration _pageTimeout = Duration(seconds: 15);
  static const int _pageAttempts = 3;

  @override
  Future<List<ReaderPage>> getPages(
    String mangaId,
    double chapterNumber,
  ) async {
    final String? cached = _chapterPaths['$mangaId:$chapterNumber'];
    final String path =
        cached ?? '/series/$mangaId/${formatChapterNumber(chapterNumber)}';
    final Uri uri = Uri.parse('$baseUrl$path');
    Object? lastError;
    for (int attempt = 0; attempt < _pageAttempts; attempt++) {
      try {
        final http.Response response = await _client
            .get(uri, headers: headers)
            .timeout(_pageTimeout);
        if (response.statusCode != 200) {
          throw SourceException('HTTP ${response.statusCode}');
        }
        final dom.Document document = html_parser.parse(response.bodyBytes);
        final List<ReaderPage> pages = _parsePages(document);
        if (pages.isEmpty) {
          throw const SourceException(
            'No pages found (chapter locked or page layout changed)',
          );
        }
        return pages;
      } on Object catch (error) {
        lastError = error;
        if (attempt < _pageAttempts - 1) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
    }
    if (lastError is SourceException) throw lastError;
    throw SourceException('$lastError');
  }

  List<ReaderPage> _parsePages(dom.Document document) {
    List<dom.Element> containers = document.querySelectorAll(
      'div.image_list, #image_list, div.chapter-images, div.chapter-content',
    );
    if (containers.isEmpty) {
      containers = document.querySelectorAll('div.reading-content');
    }
    final List<dom.Element> elements = <dom.Element>[];
    if (containers.isNotEmpty) {
      for (final dom.Element container in containers) {
        elements.addAll(
          container.querySelectorAll(
            'img, canvas[data-src], canvas[data-lazy-src]',
          ),
        );
      }
    } else {
      elements.addAll(
        document.querySelectorAll(
          'img.manga-chapter-img, div.page-break img, canvas[data-src]',
        ),
      );
    }
    final List<ReaderPage> pages = <ReaderPage>[];
    final Set<String> seen = <String>{};
    for (final dom.Element element in elements) {
      final String url = _resolvePageUrl(element);
      if (url.isEmpty || !seen.add(url)) continue;
      pages.add(ReaderPage(url: url));
    }
    return pages;
  }

  String _resolvePageUrl(dom.Element element) {
    final List<String?> candidates = <String?>[
      element.attributes['data-src'],
      element.attributes['data-lazy-src'],
      element.attributes['data-original'],
      element.attributes['src'],
    ];
    for (final String? candidate in candidates) {
      final String raw = (candidate ?? '').trim();
      if (raw.isEmpty || _isPlaceholderUrl(raw)) continue;
      final String cleaned = _cleanUrl(raw);
      if (cleaned.startsWith('//')) return 'https:$cleaned';
      final Uri? uri = Uri.tryParse(cleaned);
      if (uri == null) continue;
      if (uri.hasScheme) {
        if (uri.scheme == 'http' || uri.scheme == 'https') return cleaned;
        continue;
      }
      return Uri.parse(baseUrl).resolve(cleaned).toString();
    }
    return '';
  }

  bool _isPlaceholderUrl(String url) {
    final String lower = url.toLowerCase();
    if (lower.startsWith('data:')) return true;
    final String name = lower.split('?').first.split('/').last;
    const List<String> markers = <String>[
      'loading',
      'loader',
      'placeholder',
      'spinner',
      'blank',
      'lazy',
      'transparent',
    ];
    for (final String marker in markers) {
      if (name.contains(marker)) return true;
    }
    return false;
  }

  // ============================= Utilities ==============================

  int _lastPage(dom.Document document) {
    int last = 1;
    for (final dom.Element link in document.querySelectorAll(
      'ul.pagination a.page-link',
    )) {
      final int? value = int.tryParse(link.text.trim());
      if (value != null && value > last) last = value;
    }
    return last.clamp(1, 200);
  }

  String? _infoValue(dom.Document document, String label) {
    for (final dom.Element row in document.querySelectorAll(
      'div.full-list-info',
    )) {
      final List<dom.Element> smalls = row.querySelectorAll('small');
      if (smalls.length < 2) continue;
      if (!smalls.first.text.contains(label)) continue;
      final String value = smalls.last.text.trim();
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  String _known(String value) {
    final String text = _cleanText(value);
    return text == 'غير معروف' || text == 'غير معروفه' ? '' : text;
  }

  /// Reads the newest chapter that is not behind a paywall.
  dom.Element? _readableChapterLink(dom.Element box) {
    dom.Element? fallback;
    for (final dom.Element anchor in box.querySelectorAll('div.info ul li a')) {
      fallback ??= anchor;
      final String href = anchor.attributes['href'] ?? '';
      if (href.contains('/series/')) return anchor;
    }
    return fallback;
  }

  String _chapterKey(double number) => number == number.roundToDouble()
      ? number.toInt().toString()
      : number.toStringAsFixed(3);

  List<String> _genres(dom.Document document) {
    final Set<String> seen = <String>{};
    for (final dom.Element link in document.querySelectorAll(
      'div.review-author-info a',
    )) {
      final String text = _cleanText(link.text);
      if (text.isNotEmpty) seen.add(text);
    }
    return seen.toList(growable: false);
  }

  double _rating(dom.Document document) {
    final String text = document.querySelector('#average_rating')?.text ?? '';
    final RegExpMatch? match = RegExp(r'([0-9]+(?:[.,][0-9]+)?)')
        .firstMatch(text);
    if (match == null) return 0;
    final double value =
        double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 0;
    return value.clamp(0, 5).toDouble();
  }

  /// Parses Unix seconds, milliseconds or an ISO-8601 string into local time.
  DateTime? _parseDateAttribute(String? raw) {
    final String value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    final int? number = int.tryParse(value);
    if (number != null) {
      if (number <= 0) return null;
      final int millis = number < 100000000000 ? number * 1000 : number;
      return DateTime.fromMillisecondsSinceEpoch(
        millis,
        isUtc: true,
      ).toLocal();
    }
    final DateTime? parsed = DateTime.tryParse(value);
    return parsed?.toLocal();
  }

  String _cleanText(String value) => value
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  MangaStatus? _statusFrom(String? value) {
    final String text = value?.trim().toLowerCase() ?? '';
    if (text.contains('مكتمل') || text.contains('completed')) {
      return MangaStatus.completed;
    }
    if (text.contains('متوقف') ||
        text.contains('متروك') ||
        text.contains('hiatus') ||
        text.contains('paused')) {
      return MangaStatus.hiatus;
    }
    if (text.contains('مستمر') ||
        text.contains('قادم') ||
        text.contains('ongoing') ||
        text.contains('يعمل')) {
      return MangaStatus.ongoing;
    }
    return null;
  }

  String _statusValue(MangaStatus? status) => switch (status) {
    MangaStatus.ongoing => 'مستمرة',
    MangaStatus.completed => 'مكتمل',
    MangaStatus.hiatus => 'متوقف',
    null => '',
  };

  String _slug(String href) {
    final List<String> segments = _path(href)
        .split('/')
        .where((String part) => part.isNotEmpty)
        .toList(growable: false);
    return segments.isEmpty ? '' : segments.last;
  }

  String _path(String href) {
    if (href.startsWith('http')) return Uri.parse(href).path;
    return href.split('?').first;
  }

  String _cleanUrl(String url) => url
      .replaceAll('thumbnail_', '')
      .trim()
      // The site prints some image folders with a raw space; the CDN wants %20.
      .replaceAll(' ', '%20');

  String? _numberIn(String text) {
    final RegExpMatch? match = RegExp(r'[0-9]+(?:\.[0-9]+)?').firstMatch(text);
    return match?.group(0);
  }
}
