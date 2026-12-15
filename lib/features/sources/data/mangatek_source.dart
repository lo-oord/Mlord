import 'dart:convert';
import 'dart:math' as math;

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../latest/domain/manga_meta.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../reader/domain/reader_page.dart';
import '../domain/manga_source.dart';
import '../domain/source_exception.dart';
import '../domain/source_info.dart';
import 'mangatek_reader.dart';
import 'source_net.dart';

/// One image entry of the reader, as the site sends it.
class _ReaderImage {
  const _ReaderImage({
    required this.url,
    this.pending = false,
    this.trap = false,
  });

  final String url;
  final bool pending;
  final bool trap;
}

/// MangaTek (mangatek.com), one file: the JSON API, the Astro reader page
/// and the translated text overlay.
class MangaTekSource implements MangaSource {
  MangaTekSource({SourceHttp? http}) : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'mangatek',
    name: 'MangaTek',
    logoAsset: 'assets/sources/mangatek.png',
    homepage: 'https://mangatek.com',
    language: 'ar',
  );

  static const String _baseUrl = 'https://mangatek.com';
  static const String _apiBase = 'https://api.mangatek.com';
  static const String _overlayKey =
      'ff453871399fe268588a0936b45376022d85ed0fd1292001d5102f6a30291dc1';
  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36';

  /// The latest list of the app asks for this many works per page.
  static const int _latestPageSize = 40;

  final SourceHttp _http;

  /// Reader script bundle URL and the keys found in it, kept for the session.
  String? _bundleUrl;
  List<MangaTekReaderKeys>? _readerKeys;

  /// How many source pages make one page of the app's latest list.
  int? _latestSourcePages;
  bool? _latestSortSupported;

  @override
  SourceInfo get info => _info;

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/'),
    'Origin': _baseUrl,
  };

  Map<String, String> get _headers =>
      sourceHeaders(referer: '$_baseUrl/', xhr: true);

  Map<String, String> get _htmlHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/'),
  };

  Map<String, String> get _apiPostHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/', xhr: true),
    'Origin': _baseUrl,
    ..._fingerprintHeaders,
  };

  Map<String, String> get _fingerprintHeaders {
    const String canvasSeed = 'Mlord/Android/14';
    final String canvas = mangatekHexSha256(canvasSeed).substring(0, 16);
    final Map<String, Object?> signals = <String, Object?>{
      'ua': _userAgent,
      'lang': 'ar-EG,ar',
      'platform': 'Linux armv8l',
      'cores': 8,
      'mem': 8,
      'touch': 5,
      'tz': 'Africa/Cairo',
      'tzOffset': 120,
      'screen': '360x800x24',
      'avail': '360x800',
      'dpr': 3,
      'canvas': canvas,
      'webgl': '',
    };
    final String fp = mangatekHexSha256(jsonEncode(signals));
    const String device =
        'Linux armv8l | 360x800x24 | Africa/Cairo | cores:8 | mem:8 | '
        'touch:5 | dpr:3';
    return <String, String>{'x-fp': fp, 'x-device': device};
  }

  Map<String, Object?> get _fpcPayload {
    const String canvasSeed = 'Mlord/Android/14';
    final String canvas = mangatekHexSha256(canvasSeed).substring(0, 16);
    return <String, Object?>{
      'v': 1,
      'ua': _userAgent,
      'lang': 'ar-EG,ar',
      'platform': 'Linux armv8l',
      'cores': 8,
      'mem': 8,
      'touch': 5,
      'tz': 'Africa/Cairo',
      'tzOffset': 120,
      'screen': '360x800x24',
      'avail': '360x800',
      'dpr': 3,
      'canvas': canvas,
      'webgl': '',
      'app': <String, Object?>{
        'webdriver': false,
        'vendor': 'Google Inc.',
        'plugins': 0,
        'pdfViewer': false,
        'chromeObj': 'object',
        'androidBridge': false,
        'flutter': false,
        'reactNative': false,
        'webkitHandlers': false,
        'standalone': false,
      },
    };
  }

  Uri _api(String path, [Map<String, String>? query]) {
    return Uri.parse('$_apiBase$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  // ============================== Catalogue ==============================

  Future<({List<Manga> items, int page, int totalPages})> _mangaList({
    required int page,
    String search = '',
    String sort = '',
    String status = '',
    String tags = '',
  }) async {
    final Object? raw = await _http.getJsonValue(
      _api('/api/manga', <String, String>{
        'page': '${page < 1 ? 1 : page}',
        if (search.isNotEmpty) 'search': search,
        if (sort.isNotEmpty) 'sort': sort,
        if (status.isNotEmpty) 'status': status,
        if (tags.isNotEmpty) 'tags': tags,
      }),
      headers: _headers,
    );
    final Map<String, Object?> json =
        asMap(raw) ?? const <String, Object?>{};
    final Map<String, Object?> data =
        asMap(json['data']) ?? const <String, Object?>{};
    final List<Manga> items = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Object? entry in asList(data['mangas'])) {
      final Map<String, Object?>? map = asMap(entry);
      if (map == null) continue;
      final Manga? manga = _listManga(map);
      if (manga != null && seen.add(manga.id)) items.add(manga);
    }
    final Map<String, Object?> pagination =
        asMap(data['pagination']) ?? const <String, Object?>{};
    return (
      items: items,
      page: asInt(pagination['page']) ?? page,
      totalPages: asInt(pagination['totalPages']) ?? page,
    );
  }

  /// The latest list sorted by the source itself. Falls back to the default
  /// source order if the site does not accept the `latest` sort value.
  Future<({List<Manga> items, int page, int totalPages})> _latestMangaPage(
    int page,
  ) async {
    if (_latestSortSupported == false) return _mangaList(page: page);
    try {
      final ({List<Manga> items, int page, int totalPages}) result =
          await _mangaList(page: page, sort: 'latest');
      _latestSortSupported = true;
      return result;
    } on Object {
      if (_latestSortSupported == true) rethrow;
      _latestSortSupported = false;
      return _mangaList(page: page);
    }
  }

  Manga? _listManga(Map<String, Object?> map) {
    final String slug = asString(map['slug']).trim();
    if (slug.isEmpty) return null;
    final String title = cleanText(asString(map['title']));
    if (title.isEmpty) return null;
    return Manga(
      id: slug,
      title: title,
      coverUrl: resolveUrl(_baseUrl, asString(map['cover_image'])),
      genres: const <String>[],
      latestChapter: 0,
      updatedAt: null,
      isNew: false,
      description: '',
      releaseYear: null,
      rating: 0,
      status: null,
    );
  }

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final int target = page < 1 ? 1 : page;
    List<Manga>? probeItems;
    int? totalPages;
    if (_latestSourcePages == null) {
      final ({List<Manga> items, int page, int totalPages}) probe =
          await _latestMangaPage(1);
      probeItems = probe.items;
      totalPages = probe.totalPages;
      final int size = probe.items.length;
      _latestSourcePages = size <= 0
          ? 1
          : (size >= _latestPageSize ? 1 : (_latestPageSize / size).ceil());
    }
    final int perLogical = _latestSourcePages!;
    final int firstSourcePage = (target - 1) * perLogical + 1;
    final List<Manga> collected = <Manga>[];
    final Set<String> seen = <String>{};
    for (int i = 0; i < perLogical; i++) {
      final int sourcePage = firstSourcePage + i;
      List<Manga> pageItems;
      if (sourcePage == 1 && probeItems != null) {
        pageItems = probeItems;
      } else {
        if (totalPages != null && sourcePage > totalPages) break;
        final ({List<Manga> items, int page, int totalPages}) result =
            await _latestMangaPage(sourcePage);
        totalPages = result.totalPages;
        pageItems = result.items;
      }
      if (pageItems.isEmpty) break;
      for (final Manga manga in pageItems) {
        if (seen.add(manga.id)) collected.add(_tag(manga));
      }
      if (totalPages != null && sourcePage >= totalPages) break;
    }
    return collected;
  }

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    final String sort;
    switch (filter.sort) {
      case MangaSort.newest:
        sort = 'latest';
      case MangaSort.rating:
        sort = 'rating';
      case MangaSort.title:
        sort = '';
    }
    String status = '';
    if (filter.status != null) {
      status = switch (filter.status!) {
        MangaStatus.ongoing => 'ongoing',
        MangaStatus.completed => 'completed',
        MangaStatus.hiatus => 'hiatus',
      };
    }
    final String tags = filter.genres.isEmpty ? '' : filter.genres.first;
    final int perPage = limit.clamp(1, 60);
    final int safeOffset = offset < 0 ? 0 : offset;
    final int page = (safeOffset ~/ perPage) + 1;
    final result = await _mangaList(
      page: page,
      search: query.trim(),
      sort: sort,
      status: status,
      tags: tags,
    );
    final Iterable<Manga> sliced =
        safeOffset % perPage > 0 ? result.items.skip(safeOffset % perPage) : result.items;
    return <Manga>[
      for (final Manga manga in sliced.take(perPage)) _tag(manga),
    ];
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final result = await _latestMangaPage(1);
    return <Manga>[
      for (final Manga manga in result.items.take(limit)) _tag(manga),
    ];
  }

  @override
  Future<Manga?> fetchRandom() async {
    final result = await _latestMangaPage(1);
    if (result.items.isEmpty) return null;
    return _tag(result.items[math.Random().nextInt(result.items.length)]);
  }

  @override
  Future<MangaFacets> fetchFacets() async {
    final Object? raw = await _http.getJsonValue(
      _api('/api/tags', <String, String>{'limit': '500'}),
      headers: _headers,
    );
    final Map<String, Object?> json =
        asMap(raw) ?? const <String, Object?>{};
    final Set<String> tags = <String>{};
    for (final Object? entry in asList(json['data'])) {
      final Map<String, Object?>? map = asMap(entry);
      if (map == null) continue;
      if ((asInt(map['counter']) ?? 0) <= 0) continue;
      final String name = cleanText(asString(map['name']));
      if (name.isNotEmpty) tags.add(name);
    }
    final List<String> sorted = tags.toList()..sort();
    return MangaFacets(genres: sorted, years: const <int>[]);
  }

  // ============================== Details ==============================

  Future<Map<String, Object?>> _detailsData(String mangaId) async {
    final Object? raw = await _http.getJsonValue(
      _api('/api/manga/slug/$mangaId'),
      headers: _headers,
    );
    final Map<String, Object?> json =
        asMap(raw) ?? const <String, Object?>{};
    final Map<String, Object?>? data = asMap(json['data']);
    if (data == null) throw const SourceException('Work not found');
    return data;
  }

  List<MangaChapter> _parseChapters(String mangaId, Object? raw) {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final Object? entry in asList(raw)) {
      final Map<String, Object?>? chapter = asMap(entry);
      if (chapter == null) continue;
      final String numberText = asString(chapter['chapter_number']).trim();
      final double? number = parseChapterNumber(numberText);
      if (number == null) continue;
      final String rawTitle = cleanText(asString(chapter['title']));
      final String fallback = 'Chapter ${chapterNumberText(number)}';
      final String title = rawTitle.isEmpty ? fallback : rawTitle;
      final bool ai = asInt(chapter['isAI']) == 1;
      byNumber.putIfAbsent(
        number.toStringAsFixed(3),
        () => MangaChapter(
          number: number,
          title: ai ? '$title (مترجم)' : title,
          publishedAt: parseSourceDate(chapter['created_at']),
        ),
      );
    }
    final List<MangaChapter> sorted = byNumber.values.toList()
      ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
    return sorted;
  }

  List<String> _genres(Map<String, Object?> data) {
    final Set<String> result = <String>{};
    for (final Object? entry in asList(data['Tags'])) {
      final String name = cleanText(asString(asMap(entry)?['name']));
      if (name.isNotEmpty) result.add(name);
    }
    return result.toList(growable: false);
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final Map<String, Object?> data = await _detailsData(mangaId);
    final String title =
        cleanText(asString(data['title'])).isEmpty
        ? mangaId
        : cleanText(asString(data['title']));
    final List<MangaChapter> chapters = _parseChapters(
      mangaId,
      data['MangaChapters'],
    );
    final String cover = resolveUrl(
      _baseUrl,
      asString(data['cover_image']),
    );
    final Set<String> alternatives = <String>{};
    final String titleAr = cleanText(asString(data['title_ar']));
    if (titleAr.isNotEmpty && titleAr.toLowerCase() != title.toLowerCase()) {
      alternatives.add(titleAr);
    }
    for (final String part in asString(data['alternative_titles']).split('|')) {
      final String alt = cleanText(part);
      if (alt.isNotEmpty && alt.toLowerCase() != title.toLowerCase()) {
        alternatives.add(alt);
      }
    }
    final String author = cleanText(asString(data['author']));
    return MangaDetails(
      id: mangaId,
      title: title,
      alternativeTitle: alternatives.join(' | '),
      coverUrl: cover,
      backgroundUrl: cover,
      rating: 0,
      releaseYear: asInt(data['publication_year']) ?? 0,
      status: parseStatus(data['status']) ?? MangaStatus.ongoing,
      genres: _genres(data),
      description: htmlToText(asString(data['description'])),
      author: author.toLowerCase() == 'unknown' ? '' : author,
      artist: '',
      publisher: '',
      chapters: chapters,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final Map<String, Object?> data = await _detailsData(mangaId);
    final List<MangaChapter> chapters = _parseChapters(
      mangaId,
      data['MangaChapters'],
    );
    double? latest;
    DateTime? newest;
    for (final MangaChapter chapter in chapters) {
      if (latest == null || chapter.number > latest) latest = chapter.number;
      final DateTime? date = chapter.publishedAt;
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    final String cover = resolveUrl(
      _baseUrl,
      asString(data['cover_image']),
    );
    return MangaMeta(
      id: mangaId,
      title: cleanText(asString(data['title'])),
      coverUrl: cover.isEmpty ? null : cover,
      genres: _genres(data),
      status: parseStatus(data['status']),
      rating: 0,
      releaseYear: asInt(data['publication_year']),
      chapterCount: chapters.isEmpty ? null : chapters.length,
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    final Map<String, Object?> data = await _detailsData(mangaId);
    return _parseChapters(mangaId, data['MangaChapters']);
  }

  @override
  Future<List<double>> getChapters(String mangaId) async {
    final List<MangaChapter> chapters = await fetchChapters(mangaId);
    return chapters
        .map((MangaChapter chapter) => chapter.number)
        .toList(growable: false);
  }

  // =============================== Reader ===============================

  /// The rotating keys of the reader script: known ones first, then the ones
  /// scanned from the bundle the reader page loads.
  Future<List<MangaTekReaderKeys>> _keysFor(String html) async {
    final List<MangaTekReaderKeys>? cached = _readerKeys;
    if (cached != null) return cached;
    final List<MangaTekReaderKeys> keys = <MangaTekReaderKeys>[
      ...mangatekKnownKeys,
    ];
    final RegExpMatch? match = RegExp(
      r'/_astro/ChapterImageViewer\.[A-Za-z0-9_\-]+\.js',
    ).firstMatch(html);
    if (match != null) {
      final String bundleUrl = resolveUrl(_baseUrl, match.group(0)!);
      if (bundleUrl.isNotEmpty && bundleUrl != _bundleUrl) {
        try {
          final http.Response response = await _http.get(
            Uri.parse(bundleUrl),
            headers: <String, String>{
              'User-Agent': _userAgent,
              'Accept': '*/*',
              'Referer': '$_baseUrl/',
            },
          );
          if (response.statusCode == 200 &&
              response.body.length <= 800000) {
            for (final MangaTekReaderKeys extra
                in mangatekKeysFromBundle(response.body)) {
              final bool known = keys.any(
                (MangaTekReaderKeys item) =>
                    item.salt == extra.salt && item.n0 == extra.n0,
              );
              if (!known) keys.add(extra);
            }
            _bundleUrl = bundleUrl;
          }
        } on Object {
          // Keep the known keys; the reader still works for plain pages.
        }
      }
    }
    _readerKeys = keys;
    return keys;
  }

  /// The complete page list of a gated chapter. The embedded list only has
  /// the visible pages, so the rest comes from the signed pages call.
  Future<List<_ReaderImage>?> _fetchReaderImages({
    required String html,
    required String chapterId,
    required String token,
    required String mangaSlug,
    required String chapterRef,
  }) async {
    if (chapterId.isEmpty || token.isEmpty) return null;
    final List<MangaTekReaderKeys> keys = await _keysFor(html);
    final Object cidValue = int.tryParse(chapterId) ?? chapterId;
    for (final MangaTekReaderKeys key in keys) {
      final String proof = mangatekProof(key.salt, token, chapterId);
      try {
        final http.Response response = await _http.postJson(
          _api('/api/reader/pages'),
          <String, Object?>{
            'chapterId': cidValue,
            'mangaSlug': mangaSlug,
            'chapterNumber': chapterRef,
            'token': token,
            'proof': proof,
            'shadow': 1,
          },
          headers: _apiPostHeaders,
        );
        if (response.statusCode == 401 || response.statusCode == 403) continue;
        if (response.statusCode != 200) return null;
        final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final Map<String, Object?>? root = asMap(decoded);
        if (root == null) return null;
        if (root.containsKey('success') && root['success'] == false) continue;
        final List<_ReaderImage> images = <_ReaderImage>[];
        for (final Object? entry in asList(root['data'])) {
          if (entry is String) {
            if (entry.trim().isNotEmpty) {
              images.add(_ReaderImage(url: entry));
            }
            continue;
          }
          final Map<String, Object?>? map = asMap(entry);
          if (map == null) continue;
          images.add(
            _ReaderImage(
              url: asString(map['url']),
              pending: asBool(map['pending']),
              trap: asBool(map['isTrap']),
            ),
          );
        }
        if (images.isNotEmpty) return images;
      } on Object {
        return null;
      }
    }
    return null;
  }

  /// Unlocks and decrypts the translated text layer of an overlay chapter.
  /// Returns the overlay JSON and its page offset, or null when the site
  /// refuses to give the layer.
  Future<({Object? overlay, int offset})?> _unlockOverlay({
    required String html,
    required String chapterId,
    required String token,
    required int fallbackOffset,
  }) async {
    if (chapterId.isEmpty || token.isEmpty) return null;
    final List<MangaTekReaderKeys> keys = await _keysFor(html);
    final Object cidValue = int.tryParse(chapterId) ?? chapterId;
    for (final MangaTekReaderKeys key in keys) {
      final String proof = mangatekProof(key.salt, token, chapterId);
      final String esid = mangatekEsid(key.n0);
      Map<String, Object?> payload = <String, Object?>{
        'chapterId': cidValue,
        'token': token,
        'proof': proof,
        'esid': esid,
        'fpc': _fpcPayload,
      };
      Map<String, Object?>? answer;
      for (int attempt = 0; attempt < 2; attempt++) {
        http.Response response;
        try {
          response = await _http.postJson(
            _api('/api/reader/unlock'),
            payload,
            headers: _apiPostHeaders,
          );
        } on Object {
          break;
        }
        if (response.statusCode == 401 || response.statusCode == 403) break;
        if (response.statusCode != 200) break;
        Map<String, Object?>? map;
        try {
          final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
          final Map<String, Object?>? root = asMap(decoded);
          map = asMap(root?['data']) ?? root;
        } on Object {
          break;
        }
        if (map == null) break;
        if (map.containsKey('success') && map['success'] == false) break;
        if (asBool(map['denied'])) return null;
        final bool challenge =
            asBool(map['needs_challenge']) || asBool(map['needsChallenge']);
        if (challenge) {
          final bool turnstile =
              asBool(map['turnstile_required']) ||
              asBool(map['turnstileRequired']);
          if (turnstile) return null;
          final String nonce = asString(map['nonce']).trim();
          final int powBits =
              asInt(map['pow_bits']) ?? asInt(map['powBits']) ?? 0;
          String? pow;
          if (powBits > 0) {
            if (nonce.isEmpty) break;
            pow = await mangatekSolvePowAsync(nonce, powBits);
            if (pow == null) break;
          }
          final Map<String, Object?> retry = Map<String, Object?>.from(payload);
          if (nonce.isNotEmpty) retry['nonce'] = nonce;
          if (pow != null && pow.isNotEmpty) retry['pow'] = pow;
          payload = retry;
          continue;
        }
        answer = map;
        break;
      }
      if (answer == null) continue;
      final String overlay = asString(answer['overlay']);
      if (overlay.isEmpty) return null;
      final String ks = asString(answer['ks']);
      final String keyHex = asString(answer['key']);
      String? plain;
      try {
        if (ks.isNotEmpty) {
          plain = mangatekDecryptEnvelope(
            overlay: overlay,
            ks: ks,
            readerSeed: key.n0,
            token: token,
            chapterId: chapterId,
          );
        } else if (keyHex.isNotEmpty) {
          plain = mangatekDecryptHexBlob(overlay, keyHex);
        }
      } on Object {
        plain = null;
      }
      if (plain == null) continue;
      try {
        final Object? overlayJson = jsonDecode(plain);
        final int offset =
            asInt(answer['overlay_page_offset']) ??
            asInt(answer['overlayPageOffset']) ??
            fallbackOffset;
        return (overlay: overlayJson, offset: offset);
      } on Object {
        continue;
      }
    }
    return null;
  }

  @override
  Future<List<ReaderPage>> getPages(
    String mangaId,
    double chapterNumber,
  ) async {
    final String number = chapterNumberText(chapterNumber);
    final String readerUrl = '$_baseUrl/reader/$mangaId/$number';
    Object? lastError;
    for (int attempt = 0; attempt < 3; attempt++) {
      try {
        final http.Response response = await _http.get(
          Uri.parse(readerUrl),
          headers: _htmlHeaders,
        );
        if (response.statusCode != 200) {
          throw SourceException('HTTP ${response.statusCode}');
        }
        final List<ReaderPage> pages = await _parseReader(
          response.body,
          readerUrl,
        );
        if (pages.isNotEmpty) return pages;
        lastError = const SourceException('No pages found');
      } on Object catch (error) {
        lastError = error;
      }
      if (attempt < 2) {
        await Future<void>.delayed(Duration(milliseconds: 500 * (1 << attempt)));
      }
    }
    if (lastError is SourceException) throw lastError;
    throw const SourceException('No pages found');
  }

  Future<List<ReaderPage>> _parseReader(String html, String readerUrl) async {
    final document = html_parser.parse(html);
    String? rawProps;
    for (final element in document.querySelectorAll('[props]')) {
      final String props = element.attributes['props'] ?? '';
      if (props.contains('imageUrls')) {
        rawProps = props;
        break;
      }
    }
    if (rawProps == null) throw const SourceException('No reader props');
    final Object? decoded = jsonDecode(rawProps);
    final Object? unwrapped = _unwrapAstro(decoded);
    final Map<String, Object?> props =
        asMap(unwrapped) ?? const <String, Object?>{};

    final List<_ReaderImage> embedded = <_ReaderImage>[];
    for (final Object? entry in asList(props['imageUrls'])) {
      if (entry is String) {
        embedded.add(_ReaderImage(url: entry));
      } else {
        final Map<String, Object?>? map = asMap(entry);
        if (map == null) continue;
        embedded.add(
          _ReaderImage(
            url: asString(map['url']),
            pending: asBool(map['pending']),
            trap: asBool(map['isTrap']),
          ),
        );
      }
    }

    final String textMode = asString(props['textMode']).trim();
    final String gateMode = asString(props['gateMode']).trim();
    final String chapterId = asString(props['chapterId']).trim();
    final String token = asString(props['unlockToken']).trim();
    final String mangaSlug = asString(props['mangaSlug']).trim();
    final String chapterRef = asString(props['chapterRef']).trim().isNotEmpty
        ? asString(props['chapterRef']).trim()
        : asString(props['chapterNumber']).trim();
    final int overlayOffset = asInt(props['overlayPageOffset']) ?? 0;

    final bool hasPending = embedded.any((item) => item.pending);
    final bool gated = textMode == 'overlay' || gateMode == 'on';
    List<_ReaderImage> images = embedded;
    if ((hasPending || gated) && chapterId.isNotEmpty && token.isNotEmpty) {
      final List<_ReaderImage>? fetched = await _fetchReaderImages(
        html: html,
        chapterId: chapterId,
        token: token,
        mangaSlug: mangaSlug,
        chapterRef: chapterRef,
      );
      if (fetched != null && fetched.isNotEmpty) {
        final List<_ReaderImage> fetchedUsable = <_ReaderImage>[
          for (final _ReaderImage item in fetched)
            if (!item.trap && item.url.trim().isNotEmpty) item,
        ];
        final List<_ReaderImage> embeddedUsable = <_ReaderImage>[
          for (final _ReaderImage item in embedded)
            if (!item.trap && !item.pending && item.url.trim().isNotEmpty) item,
        ];
        // Pending entries mark a gated chapter: the pages call is the full
        // list. Otherwise only a longer list replaces the embedded one.
        if (hasPending || fetchedUsable.length > embeddedUsable.length) {
          images = fetchedUsable;
        }
      }
    }
    final List<String> imageUrls = <String>[
      for (final _ReaderImage item in images)
        if (!item.trap && item.url.trim().isNotEmpty)
          resolveUrl(readerUrl, item.url),
    ];
    if (imageUrls.isEmpty) return const <ReaderPage>[];

    Object? overlayJson;
    final String overlayBlob = asString(props['overlayBlob']).trim();
    if (overlayBlob.isNotEmpty) {
      try {
        overlayJson = jsonDecode(mangatekDecryptHexBlob(overlayBlob, _overlayKey));
      } on Object {
        overlayJson = null;
      }
    }
    int overlayPageOffset = overlayOffset;
    if (overlayJson == null &&
        textMode == 'overlay' &&
        chapterId.isNotEmpty &&
        token.isNotEmpty) {
      final ({Object? overlay, int offset})? unlocked = await _unlockOverlay(
        html: html,
        chapterId: chapterId,
        token: token,
        fallbackOffset: overlayOffset,
      );
      if (unlocked != null) {
        overlayJson = unlocked.overlay;
        overlayPageOffset = unlocked.offset;
      }
    }

    List<List<Map<String, Object?>>>? overlaysByImage;
    if (overlayJson != null) {
      try {
        overlaysByImage = _overlaysByImage(overlayJson, overlayPageOffset);
      } on Object {
        overlaysByImage = null;
      }
    }

    final Map<String, String> headers = imageHeaders;
    final List<ReaderPage> pages = <ReaderPage>[];
    for (int index = 0; index < imageUrls.length; index++) {
      final String url = imageUrls[index];
      final List<Map<String, Object?>>? overlays =
          overlaysByImage != null && index < overlaysByImage.length
          ? overlaysByImage[index]
          : null;
      if (overlays == null || overlays.isEmpty) {
        pages.add(ReaderPage(url: url, headers: headers));
        continue;
      }
      final Uri? uri = Uri.tryParse(url);
      if (uri == null) {
        pages.add(ReaderPage(url: url, headers: headers));
        continue;
      }
      pages.add(
        ReaderPage(
          url: uri.replace(fragment: jsonEncode(overlays)).toString(),
          headers: headers,
        ),
      );
    }
    return pages;
  }

  Object? _unwrapAstro(Object? node) {
    if (node is List) {
      if (node.length == 2 && node[0] is! Map && node[0] is! List) {
        return _unwrapAstro(node[1]);
      }
      return <Object?>[for (final Object? item in node) _unwrapAstro(item)];
    }
    if (node is Map) {
      final Map<String, Object?> result = <String, Object?>{};
      for (final MapEntry<Object?, Object?> entry in node.entries) {
        result['${entry.key}'] = _unwrapAstro(entry.value);
      }
      return result;
    }
    return node;
  }

  List<List<Map<String, Object?>>> _overlaysByImage(
    Object? json,
    int offset,
  ) {
    final Map<String, Object?> map =
        asMap(json) ?? const <String, Object?>{};
    int maxIndex = -1;
    final List<({int imageIndex, List<Map<String, Object?>> overlays})>
        entries = <({int imageIndex, List<Map<String, Object?>> overlays})>[];
    for (final Object? entry in asList(map['pages'])) {
      final Map<String, Object?>? page = asMap(entry);
      if (page == null) continue;
      final int pageNumber =
          asInt(page['page_number']) ?? asInt(page['pageNumber']) ?? 0;
      if (pageNumber <= 0) continue;
      final List<Map<String, Object?>> bubbles = <Map<String, Object?>>[];
      for (final Object? bubble in asList(page['overlays'])) {
        final Map<String, Object?>? raw = asMap(bubble);
        if (raw == null) continue;
        String text = asString(raw['text']);
        if (text.trim().isEmpty) {
          text = asString(raw['translated_text']).trim();
        }
        if (text.trim().isEmpty) continue;
        final Map<String, Object?> b = Map<String, Object?>.from(raw);
        b['text'] = text;
        if (!b.containsKey('angle') && b.containsKey('rotate')) {
          b['angle'] = b['rotate'];
        }
        bubbles.add(b);
      }
      if (bubbles.isEmpty) continue;
      final int imageIndex = offset + pageNumber - 1;
      if (imageIndex < 0) continue;
      if (imageIndex > maxIndex) maxIndex = imageIndex;
      entries.add((imageIndex: imageIndex, overlays: bubbles));
    }
    if (maxIndex < 0) return <List<Map<String, Object?>>>[];
    final List<List<Map<String, Object?>>> result =
        List<List<Map<String, Object?>>>.generate(
          maxIndex + 1,
          (_) => <Map<String, Object?>>[],
          growable: false,
        );
    for (final entry in entries) {
      result[entry.imageIndex] = entry.overlays;
    }
    return result;
  }
}
