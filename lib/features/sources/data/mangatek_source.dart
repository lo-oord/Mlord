import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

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
import 'aes_gcm.dart';
import 'source_net.dart';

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

  final SourceHttp _http;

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
    final result = await _mangaList(page: page);
    return <Manga>[for (final Manga manga in result.items) _tag(manga)];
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
    final result = await _mangaList(page: 1);
    return <Manga>[
      for (final Manga manga in result.items.take(limit)) _tag(manga),
    ];
  }

  @override
  Future<Manga?> fetchRandom() async {
    final result = await _mangaList(page: 1);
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
        final List<ReaderPage> pages = _parseReader(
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

  List<ReaderPage> _parseReader(String html, String readerUrl) {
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

    final List<Object?> rawImages = asList(props['imageUrls']);
    final List<({String url, bool pending, bool trap})> embedded =
        <({String url, bool pending, bool trap})>[];
    for (final Object? entry in rawImages) {
      if (entry is String) {
        embedded.add((url: entry, pending: false, trap: false));
      } else {
        final Map<String, Object?>? map = asMap(entry);
        if (map == null) continue;
        embedded.add((
          url: asString(map['url']),
          pending: asBool(map['pending']),
          trap: asBool(map['isTrap']),
        ));
      }
    }

    List<({String url, bool pending, bool trap})> images = embedded;
    if (embedded.any((item) => item.pending)) {
      // Pending pages are delivered by the pages endpoint. Without the
      // rotating reader seeds that endpoint refuses the proof, so the known
      // embedded pages are kept instead of failing the whole chapter.
      images = <({String url, bool pending, bool trap})>[
        for (final item in embedded)
          if (!item.pending) item,
      ];
    }
    final List<String> imageUrls = <String>[
      for (final item in images)
        if (!item.trap && item.url.trim().isNotEmpty)
          resolveUrl(readerUrl, item.url),
    ];
    if (imageUrls.isEmpty) return const <ReaderPage>[];

    List<List<Map<String, Object?>>>? overlaysByImage;
    final String overlayBlob = asString(props['overlayBlob']).trim();
    if (overlayBlob.isNotEmpty) {
      try {
        final String plain = _decryptHexBlob(overlayBlob);
        final Object? overlayJson = jsonDecode(plain);
        overlaysByImage = _overlaysByImage(
          overlayJson,
          asInt(props['overlayPageOffset']) ?? 0,
        );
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

  List<List<Map<String, Object?>>> _overlaysByImage(Object? json, int offset) {
    final Map<String, Object?> map =
        asMap(json) ?? const <String, Object?>{};
    int maxIndex = -1;
    final List<({int imageIndex, List<Map<String, Object?>> overlays})>
        entries = <({int imageIndex, List<Map<String, Object?>> overlays})>[];
    for (final Object? entry in asList(map['pages'])) {
      final Map<String, Object?>? page = asMap(entry);
      if (page == null) continue;
      final int pageNumber = asInt(page['page_number']) ?? 0;
      if (pageNumber <= 0) continue;
      final List<Map<String, Object?>> bubbles = <Map<String, Object?>>[];
      for (final Object? bubble in asList(page['overlays'])) {
        final Map<String, Object?>? b = asMap(bubble);
        if (b == null) continue;
        if (asString(b['text']).isEmpty) continue;
        bubbles.add(b);
      }
      if (bubbles.isEmpty) continue;
      final int imageIndex = offset + pageNumber - 1;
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

  String _decryptHexBlob(String blob) {
    final List<String> parts = blob.split(':');
    if (parts.length != 3) throw const FormatException('Bad overlay format');
    final Uint8List key = _hexDecode(_overlayKey);
    final Uint8List iv = _hexDecode(parts[0]);
    final Uint8List cipher = _hexDecode(parts[1]);
    final Uint8List tag = _hexDecode(parts[2]);
    final List<int> plain = AesGcm.decrypt(
      key: key,
      iv: iv,
      ciphertext: cipher,
      tag: tag,
    );
    return utf8.decode(plain);
  }

  Uint8List _hexDecode(String hex) {
    final String clean = hex.trim();
    if (clean.length.isOdd) throw const FormatException('Odd hex string');
    final Uint8List out = Uint8List(clean.length ~/ 2);
    for (int i = 0; i < out.length; i++) {
      out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }
}
