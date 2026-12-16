import 'dart:convert';
import 'dart:math' as math;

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

/// ProComic, using its public JSON API (procomic.net) and reader pages
/// (procomic.pro).
class ProComicSource implements MangaSource {
  ProComicSource({SourceHttp? http}) : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'procomic',
    name: 'ProComic',
    logoAsset: 'assets/sources/procomic.png',
    homepage: 'https://procomic.net',
    language: 'ar',
  );

  static const String _apiBase = 'https://procomic.net';
  static const String _readerBase = 'https://procomic.pro';

  final SourceHttp _http;
  final Map<String, String> _chapterIds = <String, String>{};
  final Map<String, String> _seriesSlugs = <String, String>{};

  Map<String, String> get _headers => sourceHeaders(
    referer: '$_apiBase/',
  ).map((String key, String value) =>
      key == 'Accept' ? MapEntry<String, String>(key, 'application/json, */*') : MapEntry<String, String>(key, value));

  @override
  SourceInfo get info => _info;

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders => <String, String>{
    ...sourceHeaders(referer: '$_readerBase/'),
    'Origin': _readerBase,
  };

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  Uri _api(String path, [Map<String, String>? query]) {
    return Uri.parse('$_apiBase$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  /// Covers on app.prochan.net answer 403, while the same paths on
  /// app.procomic.pro are public.
  String _fixImageHost(String raw) {
    final String url = raw.trim();
    if (url.isEmpty) return '';
    final Uri? uri = Uri.tryParse(url);
    if (uri != null && uri.host.toLowerCase().endsWith('prochan.net')) {
      return uri.replace(host: 'app.procomic.pro').toString();
    }
    return url;
  }

  String _appCoverValue(Object? value) {
    if (value is Map) {
      final Map<String, Object?> map = asMap(value)!;
      final Object? card = map['card'];
      if (card != null) {
        final String fromCard = _appCoverValue(card);
        if (fromCard.isNotEmpty) return fromCard;
      }
      for (final String key in const <String>['desktop', 'mobile', 'url']) {
        final String direct = asString(map[key]).trim();
        if (direct.isNotEmpty) return direct;
      }
      return '';
    }
    return asString(value).trim();
  }

  String _cover(Map<String, Object?> json) {
    final Map<String, Object?>? meta = asMap(json['metadata']);
    // Prefer the WebP app covers; the plain cover URLs are AVIF.
    final List<Object?> candidates = <Object?>[
      json['coverImageApp'],
      json['appCoverImage'],
      json['appCardImage'],
      meta?['appCoverImage'],
      meta?['appCardImage'],
      json['coverImage'],
      meta?['coverImage'],
      json['thumbnail'],
    ];
    for (final Object? candidate in candidates) {
      final String raw = _appCoverValue(candidate);
      if (raw.isEmpty) continue;
      final String resolved = resolveUrl(
        _apiBase,
        _fixImageHost(raw),
      );
      if (resolved.isNotEmpty) return resolved;
    }
    return '';
  }

  List<String> _genres(Map<String, Object?> json) {
    final Map<String, Object?>? meta = asMap(json['metadata']);
    final List<String> result = <String>[];
    for (final Object? entry in asList(meta?['genres'])) {
      final String name = cleanText(asString(entry));
      if (name.isNotEmpty && !result.contains(name)) result.add(name);
    }
    final String type = asString(json['type']).trim();
    if (type.isNotEmpty) {
      final String label = type[0].toUpperCase() + type.substring(1);
      if (!result.any((String g) => g.toLowerCase() == label.toLowerCase())) {
        result.add(label);
      }
    }
    return result;
  }

  String _person(Object? value) {
    if (value is List) {
      final List<String> names = <String>[];
      for (final Object? item in value) {
        final String name = cleanText(asString(item));
        if (name.isNotEmpty && !names.contains(name)) names.add(name);
      }
      return names.join(', ');
    }
    return cleanText(asString(value));
  }

  String _description(Map<String, Object?> json) {
    final Map<String, Object?>? meta = asMap(json['metadata']);
    final Map<String, Object?>? descriptions = asMap(meta?['descriptions']);
    final String ar = cleanText(asString(descriptions?['ar']));
    if (ar.isNotEmpty) return ar;
    final String en = cleanText(asString(descriptions?['en']));
    if (en.isNotEmpty) return en;
    return htmlToText(asString(json['description']));
  }

  Manga? _mangaFromSeries(Map<String, Object?> json) {
    final int? id = asInt(json['id']) ?? asInt(json['mangaId']);
    if (id == null) return null;
    if (asString(json['type']).toLowerCase() == 'novel') return null;
    final String title = cleanText(asString(json['title'] ?? json['mangaTitle']));
    if (title.isEmpty) return null;
    final String slug = asString(json['slug'] ?? json['mangaSlug']).trim();
    if (slug.isNotEmpty) _seriesSlugs['$id'] = slug;
    double latest = 0;
    DateTime? updated;
    for (final Object? entry in asList(json['chapters'])) {
      final Map<String, Object?>? chapter = asMap(entry);
      if (chapter == null) continue;
      final double? number = parseChapterNumber(
        chapter['chapter_number'] ?? chapter['number'],
      );
      if (number != null && number > latest) latest = number;
      final DateTime? date = parseSourceDate(
        chapter['published_at'] ?? chapter['publishedAt'] ?? chapter['created_at'],
      );
      if (date != null && (updated == null || date.isAfter(updated))) {
        updated = date;
      }
    }
    updated ??= parseSourceDate(json['updated_at'] ?? json['updatedAt']);
    final Map<String, Object?>? meta = asMap(json['metadata']);
    final int? year = asInt(meta?['year']);
    return _tag(
      Manga(
        id: '$id',
        title: title,
        coverUrl: _cover(json),
        genres: _genres(json),
        latestChapter: latest,
        updatedAt: updated,
        isNew: false,
        description: _description(json),
        releaseYear: year ?? 0,
        rating: 0,
        status: parseStatus(json['progress'] ?? json['status']),
      ),
    );
  }

  // ============================== Catalogue ==============================

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final int safePage = page < 1 ? 1 : page;
    final Map<String, Object?> json = await _http.getJson(
      _api('/api/public/content/latest-updates', <String, String>{
        'limit': '40',
        'category': 'comics',
        'page': '$safePage',
      }),
      headers: _headers,
    );
    final List<Manga> result = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Object? entry in asList(json['data'])) {
      final Map<String, Object?>? item = asMap(entry);
      if (item == null) continue;
      if (asBool(item['isBlockedSeries'])) continue;
      final Map<String, Object?> series = <String, Object?>{
        ...item,
        'title': item['mangaTitle'],
        'slug': item['mangaSlug'],
        'id': item['mangaId'],
      };
      final Manga? manga = _mangaFromSeries(series);
      if (manga == null || !seen.add(manga.id)) continue;
      result.add(manga);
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
    final int safeOffset = offset < 0 ? 0 : offset;
    final int safeLimit = limit.clamp(1, 100);
    const int perPage = 50;
    final int page = (safeOffset ~/ perPage) + 1;
    final int skip = safeOffset % perPage;
    final Map<String, Object?> json = await _http.getJson(
      _api('/api/public/series/search', <String, String>{
        'status': 'approved',
        'limit': '$perPage',
        'sort': 'latest',
        'page': '$page',
        'search': term,
      }),
      headers: _headers,
    );
    final List<Manga> items = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Object? entry in asList(json['data'])) {
      final Map<String, Object?>? map = asMap(entry);
      if (map == null) continue;
      final Manga? manga = _mangaFromSeries(map);
      if (manga == null || !seen.add(manga.id)) continue;
      items.add(manga);
    }
    return items.skip(skip).take(safeLimit).toList(growable: false);
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final int perPage = limit.clamp(1, 60);
    final Map<String, Object?> json = await _http.getJson(
      _api('/api/public/content/popular-new', <String, String>{
        'limit': '$perPage',
      }),
      headers: _headers,
    );
    final List<Manga> result = <Manga>[];
    for (final Object? entry in asList(json['data'])) {
      final Map<String, Object?>? item = asMap(entry);
      final Map<String, Object?>? content = asMap(item?['content']) ?? item;
      if (content == null) continue;
      final Manga? manga = _mangaFromSeries(content);
      if (manga != null) result.add(manga);
      if (result.length >= perPage) break;
    }
    if (result.isEmpty) return getLatest();
    return result;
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

  Future<Map<String, Object?>> _content(String mangaId) {
    return _http.getJson(
      _api('/api/public/content/$mangaId'),
      headers: _headers,
    );
  }

  Future<List<MangaChapter>> _loadChapters(String mangaId) async {
    final List<Map<String, Object?>> raw = <Map<String, Object?>>[];
    final Set<int> seenIds = <int>{};
    for (int page = 1; page <= 30; page++) {
      final Map<String, Object?> json = await _http.getJson(
        _api('/api/chapters', <String, String>{
          'contentId': mangaId,
          'page': '$page',
        }),
        headers: _headers,
      );
      final List<Object?> pageChapters = asList(json['chapters']);
      bool added = false;
      for (final Object? entry in pageChapters) {
        final Map<String, Object?>? chapter = asMap(entry);
        if (chapter == null) continue;
        final int? id = asInt(chapter['id']);
        if (id == null || !seenIds.add(id)) continue;
        raw.add(chapter);
        added = true;
      }
      if (pageChapters.isEmpty || !added || !asBool(json['hasMore'])) break;
    }
    final Map<String, ({Map<String, Object?> chapter, double number})> byNumber =
        <String, ({Map<String, Object?> chapter, double number})>{};
    for (final Map<String, Object?> chapter in raw) {
      if (asString(chapter['status']).toLowerCase() != 'approved') continue;
      if (asBool(chapter['lockedByCoins']) ||
          asBool(chapter['lockedForever']) ||
          asBool(chapter['lockedByExclusive'])) {
        continue;
      }
      final double? number = parseChapterNumber(chapter['chapter_number']);
      if (number == null) continue;
      final String key = number.toStringAsFixed(3);
      final String language = asString(chapter['language']).toUpperCase();
      final existing = byNumber[key];
      if (existing != null) {
        if (asString(existing.chapter['language']).toUpperCase() == 'AR' ||
            language != 'AR') {
          continue;
        }
      }
      byNumber[key] = (chapter: chapter, number: number);
    }
    final List<MangaChapter> chapters = <MangaChapter>[];
    for (final entry in byNumber.values) {
      final Map<String, Object?> chapter = entry.chapter;
      final double number = entry.number;
      final int? id = asInt(chapter['id']);
      if (id != null) {
        _chapterIds['$mangaId|${number.toStringAsFixed(3)}'] = '$id';
      }
      final String rawTitle = cleanText(asString(chapter['title']));
      final String label = chapterNumberText(number);
      final String title =
          rawTitle.isEmpty ||
              rawTitle == label ||
              rawTitle == 'Chapter $label' ||
              rawTitle == 'الفصل $label'
          ? ''
          : rawTitle;
      chapters.add(
        MangaChapter(
          number: number,
          title: title.isEmpty ? null : title,
          publishedAt: parseSourceDate(
            chapter['published_at'] ?? chapter['created_at'],
          ),
        ),
      );
    }
    chapters.sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
    return chapters;
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final Map<String, Object?> json = await _content(mangaId);
    final List<MangaChapter> chapters = await _loadChapters(mangaId);
    final String slug = asString(json['slug']).trim();
    if (slug.isNotEmpty) _seriesSlugs[mangaId] = slug;
    final String title = cleanText(asString(json['title']));
    final String cover = _cover(json);
    final Map<String, Object?>? meta = asMap(json['metadata']);
    final int? year = asInt(meta?['year']);
    return MangaDetails(
      id: mangaId,
      title: title.isEmpty ? mangaId : title,
      alternativeTitle: _person(meta?['altTitles']),
      coverUrl: cover,
      backgroundUrl: cover,
      rating: 0,
      releaseYear: year ?? 0,
      status:
          parseStatus(json['progress'] ?? json['status']) ?? MangaStatus.ongoing,
      genres: _genres(json),
      description: _description(json),
      author: _person(meta?['author']),
      artist: _person(meta?['artist']),
      publisher: '',
      chapters: chapters,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final Map<String, Object?> json = await _content(mangaId);
    final List<MangaChapter> chapters = await _loadChapters(mangaId);
    double? latest;
    DateTime? newest;
    for (final MangaChapter chapter in chapters) {
      if (latest == null || chapter.number > latest) latest = chapter.number;
      final DateTime? date = chapter.publishedAt;
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    final Map<String, Object?>? meta = asMap(json['metadata']);
    final int? year = asInt(meta?['year']);
    final String cover = _cover(json);
    return MangaMeta(
      id: mangaId,
      title: cleanText(asString(json['title'])),
      coverUrl: cover.isEmpty ? null : cover,
      genres: _genres(json),
      status: parseStatus(json['progress'] ?? json['status']),
      rating: 0,
      releaseYear: year,
      chapterCount: chapters.isEmpty ? null : chapters.length,
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    return _loadChapters(mangaId);
  }

  @override
  Future<List<double>> getChapters(String mangaId) async {
    final List<MangaChapter> chapters = await _loadChapters(mangaId);
    return chapters
        .map((MangaChapter chapter) => chapter.number)
        .toList(growable: false);
  }

  // =============================== Reader ===============================

  String? _jsonBlock(String text, String key, String open, String close) {
    final int keyAt = text.indexOf('"$key":');
    if (keyAt < 0) return null;
    int start = text.indexOf(open, keyAt + key.length + 2);
    if (start < 0) return null;
    int depth = 0;
    bool inString = false;
    bool escaped = false;
    for (int i = start; i < text.length; i++) {
      final String ch = text[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }
      if (ch == '"') {
        inString = true;
      } else if (ch == open) {
        depth++;
      } else if (ch == close) {
        depth--;
        if (depth == 0) return text.substring(start, i + 1);
      }
    }
    return null;
  }

  List<String> _imageUrlsFromList(Object? list) {
    final List<String> urls = <String>[];
    for (final Object? entry in asList(list)) {
      String raw = '';
      if (entry is Map) {
        final Map<String, Object?> map = asMap(entry)!;
        raw =
            asString(map['desktop']).trim().isNotEmpty
                ? asString(map['desktop']).trim()
                : asString(map['mobile'] ?? map['url']).trim();
      } else {
        raw = asString(entry).trim();
      }
      if (raw.isEmpty) continue;
      final String url = resolveUrl(_readerBase, raw);
      if (url.isNotEmpty && !urls.contains(url)) urls.add(url);
    }
    return urls;
  }

  @override
  Future<List<ReaderPage>> getPages(
    String mangaId,
    double chapterNumber,
  ) async {
    final String key = '$mangaId|${chapterNumber.toStringAsFixed(3)}';
    String? chapterId = _chapterIds[key];
    if (chapterId == null) {
      await fetchChapters(mangaId);
      chapterId = _chapterIds[key];
    }
    if (chapterId == null) {
      throw const SourceException('Chapter not found');
    }
    String slug = _seriesSlugs[mangaId] ?? '';
    if (slug.isEmpty) {
      final Map<String, Object?> content = await _content(mangaId);
      slug = asString(content['slug']).trim();
      if (slug.isNotEmpty) _seriesSlugs[mangaId] = slug;
    }
    if (slug.isEmpty) {
      throw const SourceException('Work not found');
    }
    final String numberText = chapterNumberText(chapterNumber);
    final String chapterUrl =
        '$_readerBase/ar/chapter/$slug-$numberText-$chapterId';
    final response = await _http.get(
      Uri.parse(chapterUrl),
      headers: sourceHeaders(
        referer: '$_readerBase/',
      ).map((String k, String v) => k == 'Accept'
          ? MapEntry<String, String>(
              k,
              'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            )
          : MapEntry<String, String>(k, v)),
    );
    if (response.statusCode != 200) {
      throw SourceException('HTTP ${response.statusCode}');
    }
    final String html = utf8.decode(response.bodyBytes, allowMalformed: true);
    final String normalized = html.replaceAll(r'\"', '"');
    final List<String> urls = <String>[];
    void addAll(List<String> items) {
      for (final String url in items) {
        if (!urls.contains(url)) urls.add(url);
      }
    }

    final String? appImagesRaw = _jsonBlock(normalized, 'appImages', '[', ']');
    if (appImagesRaw != null) {
      try {
        addAll(_imageUrlsFromList(jsonDecode(appImagesRaw)));
      } on Object {
        // Ignore malformed inline JSON and try deferred media below.
      }
    }

    String? deferredRaw = _jsonBlock(normalized, 'deferredMedia', '{', '}');
    if (deferredRaw != null) {
      try {
        final Map<String, Object?>? deferred = asMap(jsonDecode(deferredRaw));
        final String token = asString(deferred?['token']).trim();
        final bool requireTurnstile = asBool(deferred?['requireTurnstile']);
        if (token.isNotEmpty && !requireTurnstile) {
          final int split = asInt(deferred?['splitIndex']) ?? 0;
          final Uri deferredUri = Uri.parse(
            '$_readerBase/chapter-deferred-media/$chapterId',
          ).replace(
            queryParameters: <String, String>{
              'token': token,
              'split': '$split',
            },
          );
          final Map<String, Object?> deferredJson = await _http.getJson(
            deferredUri,
            headers: sourceHeaders(referer: chapterUrl, xhr: true),
          );
          final Map<String, Object?>? data = asMap(deferredJson['data']);
          addAll(_imageUrlsFromList(data?['images']));
        }
      } on Object {
        // Keep the public images if deferred media fails.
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
