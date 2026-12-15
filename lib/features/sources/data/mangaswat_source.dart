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

/// MangaSwat (meshmanga.com), one file: the JSON API and the source.
class MangaSwatSource implements MangaSource {
  MangaSwatSource({SourceHttp? http})
    : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'mangaswat',
    name: 'MangaSwat',
    logoAsset: 'assets/sources/mangaswat.png',
    homepage: 'https://meshmanga.com',
    language: 'ar',
  );

  static const String _baseUrl = 'https://meshmanga.com';
  static const String _appHost = 'appswat.com';
  static const String _apiBase = 'https://appswat.com/v2/api/v2';

  final SourceHttp _http;
  final Map<String, String> _chapterIds = <String, String>{};
  final Map<String, int> _genreIds = <String, int>{};

  @override
  SourceInfo get info => _info;

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/'),
  };

  Map<String, String> get _headers =>
      sourceHeaders(referer: '$_baseUrl/', xhr: true);

  Uri _api(String path, [Map<String, String>? query]) {
    return Uri.parse('$_apiBase/$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  String _appUrl(String value) {
    final String resolved = resolveUrl(_baseUrl, value);
    if (resolved.isEmpty) return '';
    final Uri? uri = Uri.tryParse(resolved);
    if (uri == null || uri.host == _appHost) return resolved;
    return uri.replace(host: _appHost).toString();
  }

  // ============================== Catalogue ==============================

  List<Manga> _parseList(Map<String, Object?> json) {
    final List<Manga> items = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Object? entry in asList(json['results'])) {
      final Map<String, Object?>? map = asMap(entry);
      if (map == null) continue;
      final Manga? manga = _listManga(map);
      if (manga != null && seen.add(manga.id)) items.add(manga);
    }
    return items;
  }

  Manga? _listManga(Map<String, Object?> map) {
    final int? id = asInt(map['id']) ?? asInt(map['serie_id']);
    if (id == null) return null;
    final String title = cleanText(asString(map['title']));
    if (title.isEmpty) return null;
    final Map<String, Object?> poster =
        asMap(map['poster']) ?? const <String, Object?>{};
    final String cover = _appUrl(
      asString(poster['medium']).isNotEmpty
          ? asString(poster['medium'])
          : asString(poster['thumbnail']),
    );
    double latest = 0;
    DateTime? newest;
    int count = asInt(map['chapters_count']) ?? 0;
    final List<Object?> chapters = asList(map['chapters']);
    if (chapters.length > count) count = chapters.length;
    for (final Object? entry in chapters) {
      final Map<String, Object?>? chapter = asMap(entry);
      if (chapter == null) continue;
      final double? number = parseChapterNumber(chapter['chapter']);
      if (number != null && number > latest) latest = number;
      final DateTime? date = parseSourceDate(chapter['created_at']);
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    final DateTime? updated = parseSourceDate(
      map['latest_chapter_updated_at'] ?? map['updated_at'],
    );
    if (updated != null && (newest == null || updated.isAfter(newest))) {
      newest = updated;
    }
    final List<String> genres = <String>{..._genres(map)}.toList(
      growable: false,
    );
    return Manga(
      id: '$id',
      title: title,
      coverUrl: cover,
      genres: genres,
      latestChapter: latest,
      updatedAt: newest,
      isNew: false,
      description: '',
      releaseYear: parseSourceDate(map['created_at'])?.year,
      rating: normalizeRating(asDouble(map['rating'])),
      status: _statusOf(map['status']),
      chapterCount: count,
    );
  }

  List<String> _genres(Map<String, Object?> map) {
    final Set<String> result = <String>{};
    final String type = cleanText(asString(asMap(map['type'])?['name']));
    if (type.isNotEmpty) result.add(type);
    for (final Object? entry in asList(map['genres'])) {
      final String name = cleanText(asString(asMap(entry)?['name']));
      if (name.isNotEmpty) result.add(name);
    }
    return result.toList(growable: false);
  }

  MangaStatus? _statusOf(Object? value) {
    final Object? raw = value is Map ? (value)['id'] : value;
    final int? id = asInt(raw);
    if (id != null) {
      return switch (id) {
        79 => MangaStatus.ongoing,
        80 => MangaStatus.completed,
        81 => MangaStatus.hiatus,
        _ => null,
      };
    }
    return parseStatus(value is Map ? (value)['name'] : value);
  }

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final Map<String, Object?> json = await _http.getJson(
      _api(
        'series/releases/',
        <String, String>{
          'page_size': '40',
          'page': '${page < 1 ? 1 : page}',
        },
      ),
      headers: _headers,
    );
    return <Manga>[for (final Manga manga in _parseList(json)) _tag(manga)];
  }

  @override
  Future<List<Manga>> search({
    required String query,
    required MangaFilter filter,
    required int offset,
    required int limit,
  }) async {
    final int perPage = limit.clamp(1, 100);
    final int safeOffset = offset < 0 ? 0 : offset;
    final int page = (safeOffset ~/ perPage) + 1;
    final int skip = safeOffset % perPage;
    final String orderBy;
    switch (filter.sort) {
      case MangaSort.rating:
        orderBy = '-rating';
      case MangaSort.title:
        orderBy = 'title';
      case MangaSort.newest:
        orderBy = '-created_at';
    }
    String status = '';
    if (filter.status != null) {
      status = switch (filter.status!) {
        MangaStatus.ongoing => '79',
        MangaStatus.completed => '80',
        MangaStatus.hiatus => '81',
      };
    }
    String genreId = '';
    if (filter.genres.isNotEmpty) {
      if (_genreIds.isEmpty) await fetchFacets();
      for (final String name in filter.genres) {
        final int? id = _genreIds[name];
        if (id != null) {
          genreId = '$id';
          break;
        }
      }
    }
    final Map<String, Object?> json = await _http.getJson(
      _api(
        'series/',
        <String, String>{
          'search': query.trim(),
          'order_by': orderBy,
          'page_size': '$perPage',
          'page': '$page',
          if (status.isNotEmpty) 'status': status,
          if (genreId.isNotEmpty) 'genres': genreId,
        },
      ),
      headers: _headers,
    );
    final List<Manga> items = _parseList(json);
    final Iterable<Manga> sliced = skip > 0 ? items.skip(skip) : items;
    return <Manga>[
      for (final Manga manga in sliced.take(perPage)) _tag(manga),
    ];
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final int perPage = limit.clamp(1, 60);
    final Map<String, Object?> json = await _http.getJson(
      _api(
        'series/',
        <String, String>{
          'order_by': '-followers_count',
          'page_size': '$perPage',
          'page': '1',
        },
      ),
      headers: _headers,
    );
    return <Manga>[
      for (final Manga manga in _parseList(json).take(perPage)) _tag(manga),
    ];
  }

  @override
  Future<Manga?> fetchRandom() async {
    final List<Manga> items = await fetchSuggestions(limit: 40);
    if (items.isEmpty) return null;
    return items[math.Random().nextInt(items.length)];
  }

  @override
  Future<MangaFacets> fetchFacets() async {
    final List<Object?> raw = asList(
      await _http.getJsonValue(_api('genres/'), headers: _headers),
    );
    final List<String> genres = <String>[];
    for (final Object? entry in raw) {
      final Map<String, Object?>? map = asMap(entry);
      if (map == null) continue;
      final String name = cleanText(asString(map['name']));
      final int? id = asInt(map['id']);
      if (name.isEmpty || id == null) continue;
      _genreIds[name] = id;
      genres.add(name);
    }
    return MangaFacets(genres: genres, years: const <int>[]);
  }

  // ============================== Details ==============================

  Future<List<MangaChapter>> _loadChapters(String mangaId) async {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    int page = 1;
    while (page <= 20) {
      final Map<String, Object?> json = await _http.getJson(
        _api(
          'series/$mangaId/chapters/',
          <String, String>{
            'order_by': '-order',
            'page_size': '200',
            'page': '$page',
          },
        ),
        headers: _headers,
      );
      for (final Object? entry in asList(json['results'])) {
        final Map<String, Object?>? chapter = asMap(entry);
        if (chapter == null) continue;
        final double? number = parseChapterNumber(chapter['chapter']);
        if (number == null) continue;
        final int? id = asInt(chapter['id']);
        if (id != null) {
          _chapterIds['$mangaId|${number.toStringAsFixed(3)}'] = '$id';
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
            publishedAt: parseSourceDate(chapter['created_at']),
          ),
        );
      }
      if (json['next'] == null) break;
      page++;
    }
    final List<MangaChapter> sorted = byNumber.values.toList()
      ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
    return sorted;
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final Map<String, Object?> map = await _http.getJson(
      _api('series/$mangaId/'),
      headers: _headers,
    );
    final List<MangaChapter> chapters = await _loadChapters(mangaId);
    final String title =
        cleanText(asString(map['title'])).isEmpty
        ? mangaId
        : cleanText(asString(map['title']));
    final Map<String, Object?> poster =
        asMap(map['poster']) ?? const <String, Object?>{};
    final String cover = _appUrl(
      asString(poster['medium']).isNotEmpty
          ? asString(poster['medium'])
          : asString(poster['thumbnail']),
    );
    final String alternative = cleanText(
      asString(map['alternative']).replaceAll('|', ' / '),
    );
    final DateTime? created = parseSourceDate(map['created_at']);
    final DateTime? published = parseSourceDate(map['published']);
    return MangaDetails(
      id: mangaId,
      title: title,
      alternativeTitle: alternative,
      coverUrl: cover,
      backgroundUrl: cover,
      rating: normalizeRating(asDouble(map['rating'])),
      releaseYear: published?.year ?? created?.year ?? 0,
      status: _statusOf(map['status']) ?? MangaStatus.ongoing,
      genres: _genres(map),
      description: htmlToText(asString(map['story'])),
      author: cleanText(asString(asMap(map['author'])?['name'])),
      artist: cleanText(asString(asMap(map['artist'])?['name'])),
      publisher: '',
      chapters: chapters,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final Map<String, Object?> map = await _http.getJson(
      _api('series/$mangaId/'),
      headers: _headers,
    );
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
    final Map<String, Object?> poster =
        asMap(map['poster']) ?? const <String, Object?>{};
    final String cover = _appUrl(
      asString(poster['medium']).isNotEmpty
          ? asString(poster['medium'])
          : asString(poster['thumbnail']),
    );
    return MangaMeta(
      id: mangaId,
      title: cleanText(asString(map['title'])),
      coverUrl: cover.isEmpty ? null : cover,
      genres: _genres(map),
      status: _statusOf(map['status']),
      rating: normalizeRating(asDouble(map['rating'])),
      releaseYear:
          parseSourceDate(map['published'])?.year ??
          parseSourceDate(map['created_at'])?.year,
      chapterCount:
          chapters.isEmpty
          ? asInt(map['chapters_count'])
          : chapters.length,
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) =>
      _loadChapters(mangaId);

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
    final Map<String, Object?> json = await _http.getJson(
      _api('chapters/$chapterId/'),
      headers: _headers,
    );
    final List<({int order, String url})> images =
        <({int order, String url})>[];
    int fallback = 0;
    for (final Object? entry in asList(json['images'])) {
      final Map<String, Object?>? image = asMap(entry);
      if (image == null) continue;
      final String url = _appUrl(asString(image['image']));
      if (url.isEmpty) continue;
      images.add((
        order: asInt(image['order']) ?? fallback,
        url: url,
      ));
      fallback++;
    }
    images.sort((a, b) => a.order.compareTo(b.order));
    final Map<String, String> headers = imageHeaders;
    return <ReaderPage>[
      for (final item in images)
        ReaderPage(url: item.url, headers: headers),
    ];
  }
}
