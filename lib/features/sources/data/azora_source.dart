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

/// Azora (azorafly.com), one file: the JSON API and the source adapter.
class AzoraSource implements MangaSource {
  AzoraSource({SourceHttp? http})
    : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'azora',
    name: 'Azora',
    logoAsset: 'assets/sources/azora.png',
    homepage: 'https://azorafly.com',
    language: 'ar',
  );

  static const String _baseUrl = 'https://azorafly.com';
  static const String _apiUrl = 'https://api.azorafly.com';

  final SourceHttp _http;
  final Map<String, int> _genreIds = <String, int>{};
  final Map<String, String> _chapterIds = <String, String>{};

  Map<String, String> get _headers =>
      sourceHeaders(referer: '$_baseUrl/', xhr: true);

  @override
  SourceInfo get info => _info;

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/'),
    'Origin': _baseUrl,
  };

  Uri _api(String path, [Map<String, String>? query]) {
    return Uri.parse('$_apiUrl$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  // ============================== Catalogue ==============================

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final List<Manga> items = await _queryPosts(
      page: page < 1 ? 1 : page,
      perPage: 40,
      search: '',
      orderBy: 'lastChapterAddedAt',
      orderDirection: 'desc',
    );
    return <Manga>[for (final Manga manga in items) _tag(manga)];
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
    final String direction;
    switch (filter.sort) {
      case MangaSort.rating:
        orderBy = 'totalViews';
        direction = 'desc';
      case MangaSort.title:
        orderBy = 'postTitle';
        direction = 'asc';
      case MangaSort.newest:
        orderBy = 'lastChapterAddedAt';
        direction = 'desc';
    }
    String status = '';
    if (filter.status != null) {
      status = switch (filter.status!) {
        MangaStatus.ongoing => 'ONGOING,COMING_SOON,MASS_RELEASED',
        MangaStatus.completed => 'COMPLETED',
        MangaStatus.hiatus => 'CANCELLED,DROPPED',
      };
    }
    String genreIds = '';
    if (filter.genres.isNotEmpty) {
      if (_genreIds.isEmpty) await fetchFacets();
      final List<String> ids = <String>[
        for (final String name in filter.genres)
          if (_genreIds[name] != null) '${_genreIds[name]}',
      ];
      genreIds = ids.join(',');
    }
    final List<Manga> items = await _queryPosts(
      page: page,
      perPage: perPage,
      search: query.trim(),
      orderBy: orderBy,
      orderDirection: direction,
      seriesStatus: status,
      genreIds: genreIds,
    );
    final Iterable<Manga> sliced = skip > 0 ? items.skip(skip) : items;
    return <Manga>[
      for (final Manga manga in sliced.take(perPage)) _tag(manga),
    ];
  }

  Future<List<Manga>> _queryPosts({
    required int page,
    required int perPage,
    required String search,
    String orderBy = 'lastChapterAddedAt',
    String orderDirection = 'desc',
    String seriesStatus = '',
    String genreIds = '',
  }) async {
    final Map<String, String> query = <String, String>{
      'perPage': '$perPage',
      'page': '$page',
      'searchTerm': search,
      'orderBy': orderBy,
      'orderDirection': orderDirection,
      if (seriesStatus.isNotEmpty) 'seriesStatus': seriesStatus,
      if (genreIds.isNotEmpty) 'genreIds': genreIds,
    };
    final Map<String, Object?> json = await _http.getJson(
      _api('/api/query', query),
      headers: _headers,
    );
    final List<Manga> items = <Manga>[];
    for (final Object? entry in asList(json['posts'])) {
      final Map<String, Object?>? post = asMap(entry);
      if (post == null) continue;
      final Manga? manga = _listManga(post);
      if (manga != null) items.add(manga);
    }
    return items;
  }

  Manga? _listManga(Map<String, Object?> post) {
    final String slug = asString(post['slug']).trim();
    if (slug.isEmpty) return null;
    if (asBool(post['isNovel'])) return null;
    if (asString(post['seriesType']).toLowerCase() == 'novel') return null;
    final String title = asString(post['postTitle']).trim();
    if (title.isEmpty) return null;
    double latest = 0;
    DateTime? updated;
    for (final Object? entry in asList(post['chapters'])) {
      final Map<String, Object?>? chapter = asMap(entry);
      if (chapter == null) continue;
      final double? number = parseChapterNumber(chapter['number']);
      if (number != null && number > latest) latest = number;
      final DateTime? date = parseSourceDate(chapter['createdAt']);
      if (date != null && (updated == null || date.isAfter(updated))) {
        updated = date;
      }
    }
    final DateTime? lastAdded = parseSourceDate(post['lastChapterAddedAt']);
    if (lastAdded != null && (updated == null || lastAdded.isAfter(updated))) {
      updated = lastAdded;
    }
    return Manga(
      id: slug,
      title: title,
      coverUrl: resolveUrl(_baseUrl, asString(post['featuredImage'])),
      genres: _genres(post),
      latestChapter: latest,
      updatedAt: updated,
      isNew: false,
      description: '',
      releaseYear:
          asInt(post['releaseYear']) ??
          parseSourceDate(post['releaseDate'])?.year,
      rating: normalizeRating(asDouble(post['averageRating']), max: 10),
      status: parseStatus(post['seriesStatus']),
    );
  }

  List<String> _genres(Map<String, Object?> post) {
    final Set<String> result = <String>{};
    final String type = asString(post['seriesType']).toUpperCase();
    final String? label = switch (type) {
      'MANGA' => 'Manga',
      'MANHUA' => 'Manhua',
      'MANHWA' => 'Manhwa',
      _ => null,
    };
    if (label != null) result.add(label);
    for (final Object? entry in asList(post['genres'])) {
      final String name = asString(asMap(entry)?['name']).trim();
      if (name.isNotEmpty) result.add(name);
    }
    return result.toList(growable: false);
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final int perPage = limit.clamp(1, 60);
    final List<Manga> items = await _queryPosts(
      page: 1,
      perPage: perPage,
      search: '',
    );
    return <Manga>[
      for (final Manga manga in items.take(perPage)) _tag(manga),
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
      await _http.getJsonValue(_api('/api/genres'), headers: _headers),
    );
    final List<String> genres = <String>[];
    for (final Object? entry in raw) {
      final Map<String, Object?>? map = asMap(entry);
      if (map == null) continue;
      final String name = asString(map['name']).trim();
      final int? id = asInt(map['id']);
      if (name.isEmpty || id == null) continue;
      _genreIds[name] = id;
      genres.add(name);
    }
    return MangaFacets(genres: genres, years: const <int>[]);
  }

  // ============================== Details ==============================

  Future<_AzoraDetailsData> _loadDetails(String mangaId) async {
    final Map<String, Object?> json = await _http.getJson(
      _api('/api/post', <String, String>{'postSlug': mangaId}),
      headers: _headers,
    );
    final Map<String, Object?> post =
        asMap(json['post']) ?? const <String, Object?>{};
    final int postId = asInt(post['id']) ?? 0;
    List<Object?> rawChapters = asList(post['chapters']);
    final int total = asInt(json['totalChapterCount']) ?? 0;
    if (rawChapters.length < total || rawChapters.isEmpty) {
      final Map<String, Object?> chapterJson = await _http.getJson(
        _api('/api/chapters', <String, String>{'postId': '$postId'}),
        headers: _headers,
      );
      final List<Object?> more = asList(
        asMap(chapterJson['post'])?['chapters'],
      );
      if (more.length > rawChapters.length) rawChapters = more;
    }
    final List<MangaChapter> chapters = _parseChapters(mangaId, rawChapters);
    return _AzoraDetailsData(post: post, chapters: chapters);
  }

  List<MangaChapter> _parseChapters(String mangaId, List<Object?> raw) {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final Object? entry in raw) {
      final Map<String, Object?>? chapter = asMap(entry);
      if (chapter == null || _isLocked(chapter)) continue;
      final double? number = parseChapterNumber(chapter['number']);
      if (number == null) continue;
      final int? id = asInt(chapter['id']);
      if (id != null) {
        _chapterIds['$mangaId|${number.toStringAsFixed(3)}'] = '$id';
      }
      final String rawTitle = cleanText(asString(chapter['title']));
      final String chapterLabel = chapterNumberText(number);
      final String? title =
          rawTitle.isEmpty ||
              rawTitle == chapterLabel ||
              rawTitle == 'Chapter $chapterLabel' ||
              rawTitle == 'الفصل $chapterLabel'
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

  bool _isLocked(Map<String, Object?> chapter) {
    if (asBool(chapter['isLocked']) || asBool(chapter['isTimeLocked'])) {
      return true;
    }
    final int price = asInt(chapter['price']) ?? 0;
    final Object? purchased = chapter['chapterPurchased'];
    if (price != 0 && purchased == false) return true;
    return false;
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final _AzoraDetailsData data = await _loadDetails(mangaId);
    final Map<String, Object?> post = data.post;
    final String title =
        asString(post['postTitle']).trim().isEmpty
        ? mangaId
        : asString(post['postTitle']).trim();
    final String cover = resolveUrl(
      _baseUrl,
      asString(post['featuredImage']),
    );
    final List<String> alternatives = <String>[];
    final String alt = cleanText(asString(post['alternativeTitles']));
    if (alt.isNotEmpty) alternatives.add(alt);
    final DateTime? released = parseSourceDate(post['releaseDate']);
    final int year = asInt(post['releaseYear']) ?? released?.year ?? 0;
    final DateTime? date = data.chapters.isEmpty
        ? null
        : data.chapters.first.publishedAt;
    return MangaDetails(
      id: mangaId,
      title: title,
      alternativeTitle: alternatives.join(' | '),
      coverUrl: cover,
      backgroundUrl: cover,
      rating: normalizeRating(asDouble(post['averageRating']), max: 10),
      releaseYear: year > 0 ? year : (date?.year ?? 0),
      status: parseStatus(post['seriesStatus']) ?? MangaStatus.ongoing,
      genres: _genres(post),
      description: htmlToText(asString(post['postContent'])),
      author: cleanText(asString(post['author'])),
      artist: cleanText(asString(post['artist'])),
      publisher: cleanText(asString(post['studio'])),
      chapters: data.chapters,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final _AzoraDetailsData data = await _loadDetails(mangaId);
    final Map<String, Object?> post = data.post;
    double? latest;
    DateTime? newest;
    for (final MangaChapter chapter in data.chapters) {
      if (latest == null || chapter.number > latest) latest = chapter.number;
      final DateTime? date = chapter.publishedAt;
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    final String cover = resolveUrl(
      _baseUrl,
      asString(post['featuredImage']),
    );
    return MangaMeta(
      id: mangaId,
      title: cleanText(asString(post['postTitle'])),
      coverUrl: cover.isEmpty ? null : cover,
      genres: _genres(post),
      status: parseStatus(post['seriesStatus']),
      rating: normalizeRating(asDouble(post['averageRating']), max: 10),
      releaseYear:
          asInt(post['releaseYear']) ??
          parseSourceDate(post['releaseDate'])?.year,
      chapterCount: data.chapters.isEmpty ? null : data.chapters.length,
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    final _AzoraDetailsData data = await _loadDetails(mangaId);
    return data.chapters;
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
    if (chapterId == null) {
      throw const SourceException('Chapter not found');
    }
    final Map<String, Object?> json = await _http.getJson(
      _api('/api/chapter', <String, String>{'chapterId': chapterId}),
      headers: _headers,
    );
    final Map<String, Object?>? chapter = asMap(json['chapter']);
    if (chapter == null) throw const SourceException('Chapter not found');
    if (asBool(chapter['isShortLinkLocked']) ||
        asBool(chapter['isLockedByCoins']) ||
        asBool(chapter['isPermanentlyLocked'])) {
      throw const SourceException('Chapter is locked');
    }
    final List<({int order, String url, int? width, int? height})> images =
        <({int order, String url, int? width, int? height})>[];
    int fallbackIndex = 0;
    for (final Object? entry in asList(chapter['images'])) {
      final Map<String, Object?>? image = asMap(entry);
      if (image == null) continue;
      final String url = resolveUrl(_baseUrl, asString(image['url']));
      if (url.isEmpty) continue;
      images.add((
        order: asInt(image['order']) ?? fallbackIndex,
        url: url,
        width: asInt(image['width']),
        height: asInt(image['height']),
      ));
      fallbackIndex++;
    }
    images.sort((a, b) => a.order.compareTo(b.order));
    final Map<String, String> headers = imageHeaders;
    return <ReaderPage>[
      for (final item in images)
        ReaderPage(
          url: item.url,
          width: item.width,
          height: item.height,
          headers: headers,
        ),
    ];
  }
}

class _AzoraDetailsData {
  const _AzoraDetailsData({required this.post, required this.chapters});

  final Map<String, Object?> post;
  final List<MangaChapter> chapters;
}
