import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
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

/// Kawii Manga (kawaiimanga.org), one file: the JSON API and the source.
class KawaiiMangaSource implements MangaSource {
  KawaiiMangaSource({SourceHttp? http})
    : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'kawiimanga',
    name: 'Kawii Manga',
    logoAsset: 'assets/sources/kawiimanga.png',
    homepage: 'https://kawaiimanga.org',
    language: 'ar',
  );

  static const String _baseUrl = 'https://kawaiimanga.org';
  static const String _apiBase = 'https://manga-api.kawaii-anime.com/api/manga';
  static const String _appKey = 'km_2026_live';
  static const String _boxKey =
      '1153b3c534368ded1f8386fe03beaa5ebb166a15f4275e25';

  final SourceHttp _http;
  final Map<String, String> _chapterIds = <String, String>{};

  String? _token;
  DateTime? _tokenExpiry;
  Future<String>? _tokenFuture;

  @override
  SourceInfo get info => _info;

  @override
  SourceCapabilities get capabilities => const SourceCapabilities(
    search: true,
    filters: false,
    suggestions: true,
    random: true,
  );

  @override
  Map<String, String> get imageHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/'),
    'Origin': _baseUrl,
  };

  Map<String, String> get _appHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/', xhr: true),
    'Origin': _baseUrl,
    'x-app-key': _appKey,
  };

  Uri _own(String action, [Map<String, String>? query]) {
    return Uri.parse('$_apiBase/own').replace(
      queryParameters: <String, String>{
        'action': action,
        ...?query,
      },
    );
  }

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  // ============================== Auth ==================================

  Future<String> _accessToken({bool force = false}) async {
    final DateTime now = DateTime.now();
    final String? current = _token;
    final DateTime? expiry = _tokenExpiry;
    if (!force && current != null && expiry != null && now.isBefore(expiry)) {
      return current;
    }
    final Future<String>? running = _tokenFuture;
    if (running != null) return running;
    final Future<String> future = _fetchToken();
    _tokenFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_tokenFuture, future)) _tokenFuture = null;
    }
  }

  Future<String> _fetchToken() async {
    final http.Response response = await _http.get(
      Uri.parse('$_apiBase/token'),
      headers: _appHeaders,
    );
    if (response.statusCode != 200) {
      throw SourceException('HTTP ${response.statusCode}');
    }
    final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final Map<String, Object?>? json = asMap(decoded);
    final String token = asString(json?['token']);
    if (token.isEmpty) throw const SourceException('No access token');
    final int expiresIn = asInt(json?['expiresIn']) ?? 0;
    _token = token;
    final int safeSeconds = expiresIn > 240 ? expiresIn - 120 : expiresIn;
    _tokenExpiry = DateTime.now().add(
      Duration(seconds: math.max(0, safeSeconds)),
    );
    return token;
  }

  Future<({http.Response response, String token})> _authorizedGet(
    Uri uri,
  ) async {
    String token = await _accessToken();
    http.Response response = await _http.get(
      uri,
      headers: <String, String>{..._appHeaders, 'x-app-token': token},
    );
    if (response.statusCode == 401) {
      token = await _accessToken(force: true);
      response = await _http.get(
        uri,
        headers: <String, String>{..._appHeaders, 'x-app-token': token},
      );
    }
    return (response: response, token: token);
  }

  Future<Map<String, Object?>> _getJson(Uri uri) async {
    final ({http.Response response, String token}) result =
        await _authorizedGet(uri);
    if (result.response.statusCode != 200) {
      throw SourceException('HTTP ${result.response.statusCode}');
    }
    final Object? decoded = jsonDecode(utf8.decode(result.response.bodyBytes));
    final Map<String, Object?>? json = asMap(decoded);
    if (json == null) throw const SourceException('Unexpected JSON shape');
    return json;
  }

  // ============================== Catalogue ==============================

  Future<List<Manga>> _browse({required int page, String? sort}) async {
    final Map<String, Object?> json = await _getJson(
      _own('browse', <String, String>{
        'page': '${page < 1 ? 1 : page}',
        if (sort != null && sort.isNotEmpty) 'sort': sort,
      }),
    );
    final List<Manga> items = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Object? entry in asList(json['results'])) {
      final Map<String, Object?>? map = asMap(entry);
      if (map == null) continue;
      final Manga? manga = _parseManga(map, withChapters: false);
      if (manga != null && seen.add(manga.id)) items.add(manga);
    }
    return items;
  }

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final List<Manga> items = await _browse(page: page);
    return <Manga>[for (final Manga manga in items) _tag(manga)];
  }

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    final String term = query.trim();
    final List<Manga> items;
    if (term.isEmpty) {
      items = await _browse(page: 1, sort: 'views');
    } else {
      final Map<String, Object?> json = await _getJson(
        _own('search', <String, String>{'q': term}),
      );
      items = <Manga>[];
      final Set<String> seen = <String>{};
      for (final Object? entry in asList(json['results'])) {
        final Map<String, Object?>? map = asMap(entry);
        if (map == null) continue;
        final Manga? manga = _parseManga(map, withChapters: false);
        if (manga != null && seen.add(manga.id)) items.add(manga);
      }
    }
    if (offset >= items.length) return const <Manga>[];
    return <Manga>[
      for (final Manga manga in items.skip(offset).take(limit)) _tag(manga),
    ];
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final List<Manga> items = await _browse(page: 1, sort: 'views');
    return <Manga>[
      for (final Manga manga in items.take(limit)) _tag(manga),
    ];
  }

  @override
  Future<Manga?> fetchRandom() async {
    final List<Manga> items = await _browse(page: 1, sort: 'views');
    if (items.isEmpty) return null;
    return _tag(items[math.Random().nextInt(items.length)]);
  }

  @override
  Future<MangaFacets> fetchFacets() async =>
      const MangaFacets(genres: <String>[], years: <int>[]);

  Manga? _parseManga(Map<String, Object?> map, {required bool withChapters}) {
    final String slug = asString(map['slug']).trim();
    if (slug.isEmpty) return null;
    final String title = cleanText(asString(map['title']));
    if (title.isEmpty) return null;
    double latest = 0;
    DateTime? newest;
    int chapterCount = 0;
    if (withChapters) {
      for (final Object? entry in asList(map['chapters'])) {
        final Map<String, Object?>? chapter = asMap(entry);
        if (chapter == null) continue;
        final double? number = parseChapterNumber(chapter['number']);
        if (number == null) continue;
        chapterCount++;
        if (number > latest) latest = number;
        final DateTime? date = parseSourceDate(chapter['createdAt']);
        if (date != null && (newest == null || date.isAfter(newest))) {
          newest = date;
        }
      }
    }
    final List<String> genres = _genres(map);
    return Manga(
      id: slug,
      title: title,
      coverUrl: resolveUrl(_baseUrl, asString(map['coverUrl'])),
      genres: genres,
      latestChapter: latest,
      updatedAt: newest,
      isNew: false,
      description: htmlToText(asString(map['description'])),
      releaseYear: null,
      rating: normalizeRating(asDouble(map['rating'])),
      status: _statusOf(map['status']),
      chapterCount: chapterCount,
    );
  }

  List<String> _genres(Map<String, Object?> map) {
    final Set<String> result = <String>{};
    final String type = asString(map['type']).toLowerCase();
    final String? label = switch (type) {
      'manga' => 'Manga',
      'manhua' => 'Manhua',
      'manhwa' => 'Manhwa',
      _ => null,
    };
    if (label != null) result.add(label);
    for (final Object? entry in asList(map['genres'])) {
      final String name = cleanText(asString(entry));
      if (name.isNotEmpty) result.add(name);
    }
    return result.toList(growable: false);
  }

  MangaStatus _statusOf(Object? value) {
    final String status = asString(value).toLowerCase().trim();
    return switch (status) {
      'completed' => MangaStatus.completed,
      'cancelled' || 'dropped' => MangaStatus.hiatus,
      'ongoing' || 'coming_soon' => MangaStatus.ongoing,
      _ => MangaStatus.ongoing,
    };
  }

  String _valid(String? value) {
    final String text = cleanText(value ?? '');
    if (text.isEmpty || text.toLowerCase() == 'unknown') return '';
    return text;
  }

  List<MangaChapter> _parseChapters(String mangaId, Object? raw) {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final Object? entry in asList(raw)) {
      final Map<String, Object?>? chapter = asMap(entry);
      if (chapter == null) continue;
      final double? number = parseChapterNumber(chapter['number']);
      if (number == null) continue;
      final String id = asString(chapter['id']);
      if (id.isNotEmpty) {
        _chapterIds['$mangaId|${number.toStringAsFixed(3)}'] = id;
      }
      final String label = chapterNumberText(number);
      final String rawTitle = cleanText(asString(chapter['title']));
      final String? title =
          rawTitle.isEmpty ||
              rawTitle == label ||
              rawTitle == 'الفصل $label' ||
              rawTitle == 'Chapter $label'
          ? null
          : rawTitle;
      byNumber.putIfAbsent(
        number.toStringAsFixed(3),
        () => MangaChapter(
          number: number,
          title: title,
          publishedAt: parseSourceDate(chapter['createdAt']),
        ),
      );
    }
    final List<MangaChapter> sorted = byNumber.values.toList()
      ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
    return sorted;
  }

  Future<Map<String, Object?>> _fetchSeries(String slug) async {
    return _getJson(_own('series', <String, String>{'slug': slug}));
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final Map<String, Object?> map = await _fetchSeries(mangaId);
    final String title =
        cleanText(asString(map['title'])).isEmpty
        ? mangaId
        : cleanText(asString(map['title']));
    final String cover = resolveUrl(_baseUrl, asString(map['coverUrl']));
    final List<MangaChapter> chapters = _parseChapters(
      mangaId,
      map['chapters'],
    );
    final Set<String> alternatives = <String>{};
    final String titleAr = cleanText(asString(map['titleAr']));
    if (titleAr.isNotEmpty && titleAr.toLowerCase() != title.toLowerCase()) {
      alternatives.add(titleAr);
    }
    for (final Object? entry in asList(map['altTitles'])) {
      final String alt = cleanText(asString(entry));
      if (alt.isNotEmpty && alt.toLowerCase() != title.toLowerCase()) {
        alternatives.add(alt);
      }
    }
    final DateTime? newest = chapters.isEmpty
        ? null
        : chapters.last.publishedAt;
    return MangaDetails(
      id: mangaId,
      title: title,
      alternativeTitle: alternatives.join(' | '),
      coverUrl: cover,
      backgroundUrl: cover,
      rating: normalizeRating(asDouble(map['rating'])),
      releaseYear: newest?.year ?? 0,
      status: _statusOf(map['status']),
      genres: _genres(map),
      description: htmlToText(asString(map['description'])),
      author: _valid(asString(map['author'])),
      artist: _valid(asString(map['artist'])),
      publisher: '',
      chapters: chapters,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final Map<String, Object?> map = await _fetchSeries(mangaId);
    final List<MangaChapter> chapters = _parseChapters(
      mangaId,
      map['chapters'],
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
    final String cover = resolveUrl(_baseUrl, asString(map['coverUrl']));
    return MangaMeta(
      id: mangaId,
      title: cleanText(asString(map['title'])),
      coverUrl: cover.isEmpty ? null : cover,
      genres: _genres(map),
      status: _statusOf(map['status']),
      rating: normalizeRating(asDouble(map['rating'])),
      releaseYear: newest?.year,
      chapterCount: chapters.isEmpty ? null : chapters.length,
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    final Map<String, Object?> map = await _fetchSeries(mangaId);
    return _parseChapters(mangaId, map['chapters']);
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
    String? chapterId = _chapterIds['$mangaId|${chapterNumber.toStringAsFixed(3)}'];
    if (chapterId == null) {
      await fetchChapters(mangaId);
      chapterId = _chapterIds['$mangaId|${chapterNumber.toStringAsFixed(3)}'];
    }
    if (chapterId == null) throw const SourceException('Chapter not found');
    final ({http.Response response, String token}) result =
        await _authorizedGet(
          _own('pages', <String, String>{'chapterId': chapterId}),
        );
    if (result.response.statusCode != 200) {
      throw SourceException('HTTP ${result.response.statusCode}');
    }
    final Object? decoded = jsonDecode(utf8.decode(result.response.bodyBytes));
    final Map<String, Object?>? json = asMap(decoded);
    final Map<String, Object?>? box = asMap(json?['box']);
    if (box == null) throw const SourceException('No page box');
    final String i = asString(box['i']);
    final String d = asString(box['d']);
    if (i.isEmpty || d.isEmpty) throw const SourceException('Empty page box');
    final String token = result.token;
    final String suffix = token.length > 24
        ? token.substring(token.length - 24)
        : token;
    final Uint8List key = Uint8List.fromList(
      sha256.convert(utf8.encode('$_boxKey|$suffix')).bytes,
    );
    final Uint8List iv = base64.decode(base64.normalize(i));
    final Uint8List raw = base64.decode(base64.normalize(d));
    if (raw.length <= 16) throw const SourceException('Invalid page box');
    final Uint8List cipherText = Uint8List.sublistView(raw, 0, raw.length - 16);
    final Uint8List tag = Uint8List.sublistView(raw, raw.length - 16);
    late final String plain;
    try {
      final List<int> bytes = AesGcm.decrypt(
        key: key,
        iv: iv,
        ciphertext: cipherText,
        tag: tag,
      );
      plain = utf8.decode(bytes);
    } on Object {
      throw const SourceException('Unable to read chapter pages');
    }
    final Map<String, Object?>? pagesJson = asMap(jsonDecode(plain));
    final Map<String, String> headers = imageHeaders;
    final List<ReaderPage> pages = <ReaderPage>[];
    for (final Object? entry in asList(pagesJson?['pages'])) {
      final String url = resolveUrl(_baseUrl, asString(entry));
      if (url.isEmpty) continue;
      pages.add(ReaderPage(url: url, headers: headers));
    }
    return pages;
  }
}
