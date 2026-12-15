import 'dart:async';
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

/// MangaTime (mangatime.org), one file: the tRPC API and the source.
class MangaTimeSource implements MangaSource {
  MangaTimeSource({SourceHttp? http}) : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'mangatime',
    name: 'MangaTime',
    logoAsset: 'assets/sources/mangatime.png',
    homepage: 'https://mangatime.org',
    language: 'ar',
  );

  static const String _baseUrl = 'https://mangatime.org';

  final SourceHttp _http;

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
  Map<String, String> get imageHeaders => sourceHeaders(referer: '$_baseUrl/');

  Map<String, String> get _headers =>
      sourceHeaders(referer: '$_baseUrl/', xhr: true);

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  String _imageUrl(String value) {
    final String raw = value.trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http')) return raw.replaceAll(' ', '%20');
    return '$_baseUrl${raw.startsWith('/') ? raw : '/$raw'}'
        .replaceAll(' ', '%20');
  }

  // ============================== tRPC ==================================

  Future<Object?> _trpc(String endpoint, Map<String, Object?> input) async {
    final Uri uri = Uri.parse('$_baseUrl/api/trpc/$endpoint').replace(
      queryParameters: <String, String>{
        'batch': '1',
        'input': jsonEncode(<String, Object?>{
          '0': <String, Object?>{'json': input},
        }),
      },
    );
    final Object? raw = await _http.getJsonValue(uri, headers: _headers);
    final List<Object?> list = asList(raw);
    if (list.isEmpty) throw const SourceException('Empty API response');
    final Map<String, Object?>? first = asMap(list.first);
    if (first?['error'] != null) throw const SourceException('API error');
    final Map<String, Object?>? result = asMap(first?['result']);
    final Map<String, Object?>? data = asMap(result?['data']);
    final Object? json = data?['json'];
    if (json == null) throw const SourceException('Missing API payload');
    return json;
  }

  Future<List<Manga>> _searchSeries({
    required int page,
    required int limit,
    required String sortBy,
    required String query,
  }) async {
    final Object? raw = await _trpc(
      'search.searchSeries',
      <String, Object?>{
        'page': page < 1 ? 1 : page,
        'limit': limit.clamp(1, 60),
        'sortBy': sortBy,
        'sortOrder': 'desc',
        'query': query,
      },
    );
    final Map<String, Object?> json =
        asMap(raw) ?? const <String, Object?>{};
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
    final String slug = asString(map['slug']).trim();
    if (slug.isEmpty) return null;
    final String id = asString(map['id']).trim();
    final String mangaId = id.isEmpty ? slug : '$slug#$id';
    final String title = cleanText(asString(map['title']));
    if (title.isEmpty) return null;
    final Map<String, Object?>? latest = asMap(map['latestChapter']);
    final Set<String> genreSet = <String>{..._genresFromList(map['genres'])};
    final String type = cleanText(asString(map['type']));
    if (type.isNotEmpty) genreSet.add(type);
    final List<String> genres = genreSet.toList(growable: false);
    return Manga(
      id: mangaId,
      title: title,
      coverUrl: _imageUrl(asString(map['coverUrl'])),
      genres: genres,
      latestChapter: parseChapterNumber(latest?['number']) ?? 0,
      updatedAt:
          parseSourceDate(latest?['releasedAt']) ??
          parseSourceDate(map['lastChapterAt']),
      isNew: false,
      description: htmlToText(asString(map['description'])),
      releaseYear:
          asInt(map['year']) ?? parseSourceDate(map['publishedAt'])?.year,
      rating: normalizeRating(asDouble(map['rating']), max: 10),
      status: parseStatus(map['status']),
      chapterCount: asInt(map['chapterCount']) ?? 0,
    );
  }

  List<String> _genresFromList(Object? raw) {
    final Set<String> result = <String>{};
    for (final Object? entry in asList(raw)) {
      final String name = cleanText(
        asString(entry is Map ? entry['name'] : entry),
      );
      if (name.isNotEmpty) result.add(name);
    }
    return result.toList(growable: false);
  }

  // ============================== Catalogue ==============================

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final List<Manga> items = await _searchSeries(
      page: page,
      limit: 40,
      sortBy: 'recent',
      query: '',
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
    final int perPage = limit.clamp(1, 60);
    final int safeOffset = offset < 0 ? 0 : offset;
    final int page = (safeOffset ~/ perPage) + 1;
    final int skip = safeOffset % perPage;
    final List<Manga> items = await _searchSeries(
      page: page,
      limit: perPage,
      sortBy: 'popularity',
      query: query.trim(),
    );
    final Iterable<Manga> sliced = skip > 0 ? items.skip(skip) : items;
    return <Manga>[
      for (final Manga manga in sliced.take(perPage)) _tag(manga),
    ];
  }

  @override
  Future<List<Manga>> fetchSuggestions({int limit = 10}) async {
    final int perPage = limit.clamp(1, 60);
    final List<Manga> items = await _searchSeries(
      page: 1,
      limit: perPage,
      sortBy: 'recent',
      query: '',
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
  Future<MangaFacets> fetchFacets() async =>
      const MangaFacets(genres: <String>[], years: <int>[]);

  // ============================== Details ==============================

  String _slugOf(String mangaId) {
    final int index = mangaId.indexOf('#');
    return index > 0 ? mangaId.substring(0, index) : mangaId;
  }

  String _seriesIdOf(String mangaId) {
    final int index = mangaId.indexOf('#');
    return index > 0 ? mangaId.substring(index + 1) : '';
  }

  String _altOf(Object? entry) {
    if (entry == null) return '';
    if (entry is String) return cleanText(entry);
    if (entry is List) {
      return entry.map((Object? item) => asString(item)).join().trim();
    }
    if (entry is Map) {
      final List<MapEntry<int, String>> parts = <MapEntry<int, String>>[];
      for (final MapEntry<Object?, Object?> item in entry.entries) {
        final int? index = asInt(item.key);
        if (index != null) parts.add(MapEntry<int, String>(index, asString(item.value)));
      }
      parts.sort((a, b) => a.key.compareTo(b.key));
      return parts.map((e) => e.value).join().trim();
    }
    return '';
  }

  List<MangaChapter> _parseChapters(Object? raw) {
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final Object? entry in asList(raw)) {
      final Map<String, Object?>? chapter = asMap(entry);
      if (chapter == null) continue;
      final double? number = parseChapterNumber(chapter['number']);
      if (number == null) continue;
      final String label = chapterNumberText(number);
      final String rawTitle = cleanText(asString(chapter['title']));
      final String? title =
          rawTitle.isEmpty ||
              rawTitle == label ||
              rawTitle == 'Chapter $label' ||
              rawTitle == 'الفصل $label' ||
              rawTitle == 'Chapter $label -'
          ? null
          : rawTitle;
      byNumber.putIfAbsent(
        number.toStringAsFixed(3),
        () => MangaChapter(
          number: number,
          title: title,
          publishedAt: parseSourceDate(chapter['publishedAt']),
        ),
      );
    }
    final List<MangaChapter> sorted = byNumber.values.toList()
      ..sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
    return sorted;
  }

  Future<Map<String, Object?>> _seriesBySlug(String slug) async {
    final Object? raw = await _trpc(
      'content.getSeriesBySlug',
      <String, Object?>{'slug': slug},
    );
    final Map<String, Object?>? map = asMap(raw);
    if (map == null) throw const SourceException('Work not found');
    return map;
  }

  Future<List<MangaChapter>> _chaptersOf(String seriesId) async {
    final Object? raw = await _trpc(
      'content.getChapters',
      <String, Object?>{'seriesId': seriesId, 'limit': -1},
    );
    final Map<String, Object?> map =
        asMap(raw) ?? const <String, Object?>{};
    return _parseChapters(map['chapters']);
  }

  List<String> _genresOf(Map<String, Object?> map) {
    final Set<String> result = <String>{
      ..._genresFromList(map['genres']),
    };
    final String type = cleanText(asString(map['type']));
    if (type.isNotEmpty) result.add(type);
    return result.toList(growable: false);
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final String slug = _slugOf(mangaId);
    final Map<String, Object?> map = await _seriesBySlug(slug);
    final String seriesId = _seriesIdOf(mangaId).isNotEmpty
        ? _seriesIdOf(mangaId)
        : asString(map['id']);
    final List<MangaChapter> chapters = seriesId.isEmpty
        ? const <MangaChapter>[]
        : await _chaptersOf(seriesId);
    final String title =
        cleanText(asString(map['title'])).isEmpty
        ? slug
        : cleanText(asString(map['title']));
    final String cover = _imageUrl(asString(map['coverUrl']));
    final Set<String> alternatives = <String>{};
    for (final Object? entry in <Object?>[
      map['nameAr'],
      map['nameEn'],
      ...asList(map['alternativeTitles']),
    ]) {
      final String alt = _altOf(entry);
      if (alt.isNotEmpty && alt.toLowerCase() != title.toLowerCase()) {
        alternatives.add(alt);
      }
    }
    final Map<String, Object?> stats =
        asMap(map['stats']) ?? const <String, Object?>{};
    final double rating = normalizeRating(
      asDouble(stats['rating']) ?? asDouble(map['rating']),
      max: 10,
    );
    final int year =
        asInt(map['year']) ??
        parseSourceDate(map['publishedAt'])?.year ??
        parseSourceDate(map['createdAt'])?.year ??
        0;
    return MangaDetails(
      id: mangaId,
      title: title,
      alternativeTitle: alternatives.join(' | '),
      coverUrl: cover,
      backgroundUrl: cover,
      rating: rating,
      releaseYear: year,
      status: parseStatus(map['status']) ?? MangaStatus.ongoing,
      genres: _genresOf(map),
      description: htmlToText(asString(map['description'])),
      author: cleanText(asString(map['author'])),
      artist: cleanText(asString(map['artist'])),
      publisher: cleanText(asString(asMap(map['team'])?['name'])),
      chapters: chapters,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final String slug = _slugOf(mangaId);
    final Map<String, Object?> map = await _seriesBySlug(slug);
    final Map<String, Object?> stats =
        asMap(map['stats']) ?? const <String, Object?>{};
    final String seriesId = asString(map['id']);
    final List<MangaChapter> chapters = seriesId.isEmpty
        ? const <MangaChapter>[]
        : await _chaptersOf(seriesId);
    double? latest;
    DateTime? newest;
    for (final MangaChapter chapter in chapters) {
      if (latest == null || chapter.number > latest) latest = chapter.number;
      final DateTime? date = chapter.publishedAt;
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    final String cover = _imageUrl(asString(map['coverUrl']));
    return MangaMeta(
      id: mangaId,
      title: cleanText(asString(map['title'])),
      coverUrl: cover.isEmpty ? null : cover,
      genres: _genresOf(map),
      status: parseStatus(map['status']),
      rating: normalizeRating(
        asDouble(stats['rating']) ?? asDouble(map['rating']),
        max: 10,
      ),
      releaseYear:
          asInt(map['year']) ??
          parseSourceDate(map['publishedAt'])?.year,
      chapterCount:
          asInt(stats['chapterCount']) ??
          (chapters.isEmpty ? null : chapters.length),
      latestChapter: latest,
      updatedAt:
          newest ??
          parseSourceDate(map['lastChapterAt']) ??
          parseSourceDate(map['updatedAt']),
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    final String slug = _slugOf(mangaId);
    String seriesId = _seriesIdOf(mangaId);
    if (seriesId.isEmpty) {
      final Map<String, Object?> map = await _seriesBySlug(slug);
      seriesId = asString(map['id']);
    }
    if (seriesId.isEmpty) return const <MangaChapter>[];
    return _chaptersOf(seriesId);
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
    final String slug = _slugOf(mangaId);
    final Object? raw = await _trpc(
      'content.getChapterPages',
      <String, Object?>{
        'seriesSlug': slug,
        'chapterNumber': chapterNumber.toInt(),
      },
    );
    final Map<String, Object?>? map = asMap(raw);
    if (map == null) throw const SourceException('Chapter not found');
    if (!asBool(map['isUnlocked'])) {
      throw const SourceException('Chapter is locked');
    }
    final String seriesId = asString(map['seriesId']);
    final String chapterId = asString(map['id']);
    if (seriesId.isNotEmpty && chapterId.isNotEmpty) {
      unawaited(
        _trpc(
          'content.trackView',
          <String, Object?>{
            'seriesId': seriesId,
            'chapterId': chapterId,
          },
        ).then((Object? _) {}, onError: (Object _) {}),
      );
    }
    final List<Object?> dimensions = asList(map['pageDimensions']);
    final Map<String, String> headers = imageHeaders;
    final List<ReaderPage> pages = <ReaderPage>[];
    final List<Object?> urls = asList(map['pages']);
    for (int index = 0; index < urls.length; index++) {
      final String url = _imageUrl(asString(urls[index]));
      if (url.isEmpty) continue;
      final Map<String, Object?>? size =
          index < dimensions.length ? asMap(dimensions[index]) : null;
      pages.add(
        ReaderPage(
          url: url,
          width: asInt(size?['w']),
          height: asInt(size?['h']),
          headers: headers,
        ),
      );
    }
    return pages;
  }
}

