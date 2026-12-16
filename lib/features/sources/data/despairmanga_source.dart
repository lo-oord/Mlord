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

/// Despair Manga (despair-manga.net), reading the public Supabase API of the
/// site. The HTML pages of despair-world.com sit behind a Cloudflare challenge,
/// while the mirror domain serves the same data without one.
class DespairMangaSource implements MangaSource {
  DespairMangaSource({SourceHttp? http})
    : _http = http ?? SourceHttp(_info.id);

  static const SourceInfo _info = SourceInfo(
    id: 'despairmanga',
    name: 'Despair Manga',
    logoAsset: 'assets/sources/despairmanga.png',
    homepage: 'https://despair-manga.net',
    language: 'ar',
  );

  static const String _baseUrl = 'https://despair-manga.net';
  static const String _apiBase = '$_baseUrl/supabase-api';

  /// Public anonymous key that ships inside the site's web bundle.
  static const String _anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
      'eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzkwMzczMDE4LCJleHAiOjE5NDgwNTMwMTh9.'
      'xYgAlC_9SuUCdzdff6wBYGWzYFmAI9apP_mk4DCPaVI';

  static const String _listSelect =
      'id,title_ar,title_en,cover_url,thumbnail_url,genres,synopsis,status,'
      'chapters_count,type,author_or_studio,updated_at,rating_avg,release_year';

  static const List<String> _defaultGenres = <String>[
    'أكشن',
    'مغامرة',
    'خيال',
    'دراما',
    'رومانسي',
    'شونين',
    'سينين',
    'شريحة من الحياة',
    'نفسي',
    'غموض',
    'إثارة',
    'رعب',
    'فنون قتالية',
    'مأساة',
    'تاريخي',
    'رياضي',
    'مدرسي',
    'شياطين',
    'سحر',
    'مانهوا',
    'كوميديا',
    'تناسخ',
    'خارق للطبيعة',
    'عسكري',
  ];

  final SourceHttp _http;
  final Map<String, String> _chapterIds = <String, String>{};

  Map<String, String> get _apiHeaders => <String, String>{
    ...sourceHeaders(referer: '$_baseUrl/', xhr: true),
    'apikey': _anonKey,
    'Authorization': 'Bearer $_anonKey',
  };

  @override
  SourceInfo get info => _info;

  @override
  SourceCapabilities get capabilities => SourceCapabilities.full;

  @override
  Map<String, String> get imageHeaders =>
      sourceHeaders(referer: '$_baseUrl/');

  Manga _tag(Manga manga) => manga.copyWith(sourceId: _info.id);

  Future<List<Map<String, Object?>>> _query(
    String table,
    Map<String, String> query,
  ) async {
    final Uri uri = Uri.parse(
      '$_apiBase/rest/v1/$table',
    ).replace(queryParameters: query);
    final Object? value = await _http.getJsonValue(uri, headers: _apiHeaders);
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[];
    for (final Object? entry in asList(value)) {
      final Map<String, Object?>? map = asMap(entry);
      if (map != null) rows.add(map);
    }
    return rows;
  }

  /// Rewrites the storage URLs to the mirror domain, which never answers with
  /// a Cloudflare challenge.
  String _mirrorUrl(String raw) {
    final String value = raw.trim();
    if (value.isEmpty) return '';
    final Uri? uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) {
      final String host = uri.host.toLowerCase();
      if (host == 'despair-world.com' ||
          host == 'www.despair-world.com' ||
          host == 'test.despair-world.com' ||
          host == 'despair-manga.net') {
        return uri.replace(scheme: 'https', host: 'despair-manga.net').toString();
      }
      return value.replaceAll(' ', '%20');
    }
    return resolveUrl('$_baseUrl/', value);
  }

  String _coverOf(Map<String, Object?> work) {
    final String thumb = _mirrorUrl(asString(work['thumbnail_url']));
    if (thumb.isNotEmpty) return thumb;
    return _mirrorUrl(asString(work['cover_url']));
  }

  List<String> _genresOf(Map<String, Object?> work) {
    final List<String> result = <String>[];
    for (final Object? entry in asList(work['genres'])) {
      final String name = cleanText(asString(entry));
      if (name.isNotEmpty && !result.contains(name)) result.add(name);
    }
    return result;
  }

  Manga _mangaFromWork(Map<String, Object?> work) {
    final String id = asString(work['id']).trim();
    String title = cleanText(asString(work['title_ar']));
    if (title.isEmpty) title = cleanText(asString(work['title_en']));
    if (title.isEmpty) title = id;
    return _tag(
      Manga(
        id: id,
        title: title,
        coverUrl: _coverOf(work),
        genres: _genresOf(work),
        latestChapter: asDouble(work['chapters_count']) ?? 0,
        updatedAt: parseSourceDate(work['updated_at']),
        isNew: false,
        description: asString(work['synopsis']).trim(),
        releaseYear: asInt(work['release_year']) ?? 0,
        rating: normalizeRating(asDouble(work['rating_avg']), max: 10),
        status: parseStatus(work['status']),
      ),
    );
  }

  String _cleanSearchTerm(String query) {
    return query
        .trim()
        .replaceAll(RegExp(r'[,()*"\\]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // ============================== Catalogue ==============================

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    const int pageSize = 30;
    final int safePage = page < 1 ? 1 : page;
    final List<Map<String, Object?>> rows = await _query(
      'manga_works',
      <String, String>{
        'select': _listSelect,
        'hidden': 'eq.false',
        'order': 'updated_at.desc',
        'limit': '$pageSize',
        'offset': '${(safePage - 1) * pageSize}',
      },
    );
    final List<Manga> result = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Map<String, Object?> row in rows) {
      final Manga manga = _mangaFromWork(row);
      if (manga.id.isEmpty || !seen.add(manga.id)) continue;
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
    final String term = _cleanSearchTerm(query);
    if (term.isEmpty) return const <Manga>[];
    final int safeOffset = offset < 0 ? 0 : offset;
    final int safeLimit = limit.clamp(1, 100);
    final String pattern = '*$term*';
    final List<Map<String, Object?>> rows = await _query(
      'manga_works',
      <String, String>{
        'select': _listSelect,
        'hidden': 'eq.false',
        'or':
            '(title_ar.ilike.$pattern,title_en.ilike.$pattern,'
            'slug.ilike.$pattern)',
        'order': 'updated_at.desc',
        'limit': '$safeLimit',
        'offset': '$safeOffset',
      },
    );
    final List<Manga> result = <Manga>[];
    final Set<String> seen = <String>{};
    for (final Map<String, Object?> row in rows) {
      final Manga manga = _mangaFromWork(row);
      if (manga.id.isEmpty || !seen.add(manga.id)) continue;
      result.add(manga);
    }
    return result;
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
    return const MangaFacets(genres: _defaultGenres, years: <int>[]);
  }

  // ============================== Details ==============================

  Future<Map<String, Object?>> _work(String mangaId) async {
    List<Map<String, Object?>> rows = await _query(
      'manga_works',
      <String, String>{
        'select': '*',
        'id': 'eq.$mangaId',
        'limit': '1',
      },
    );
    if (rows.isEmpty) {
      rows = await _query(
        'manga_works',
        <String, String>{
          'select': '*',
          'slug': 'eq.$mangaId',
          'limit': '1',
        },
      );
    }
    if (rows.isEmpty) throw const SourceException('Work not found');
    return rows.first;
  }

  Future<List<MangaChapter>> _loadChapters(String mangaId) async {
    final List<Map<String, Object?>> rows = await _query(
      'chapters',
      <String, String>{
        'select': 'id,chapter_number,title,created_at,publish_at',
        'work_id': 'eq.$mangaId',
        'order': 'chapter_number.asc',
        'limit': '2000',
      },
    );
    final Map<String, MangaChapter> byNumber = <String, MangaChapter>{};
    for (final Map<String, Object?> row in rows) {
      final double? number = parseChapterNumber(row['chapter_number']);
      if (number == null) continue;
      final String key = number.toStringAsFixed(3);
      final String? id = asString(row['id']).trim().isEmpty
          ? null
          : asString(row['id']).trim();
      if (id != null) _chapterIds['$mangaId|$key'] = id;
      String rawTitle = cleanText(asString(row['title']));
      final int dash = rawTitle.lastIndexOf(' - ');
      if (dash >= 0) rawTitle = rawTitle.substring(dash + 3).trim();
      final String label = chapterNumberText(number);
      final String title =
          rawTitle.isEmpty ||
              rawTitle == label ||
              rawTitle == 'Chapter $label' ||
              rawTitle == 'الفصل $label'
          ? ''
          : rawTitle;
      final DateTime? date =
          parseSourceDate(row['publish_at']) ??
          parseSourceDate(row['created_at']);
      byNumber.putIfAbsent(
        key,
        () => MangaChapter(
          number: number,
          title: title.isEmpty ? null : title,
          publishedAt: date,
        ),
      );
    }
    final List<MangaChapter> chapters = byNumber.values.toList();
    chapters.sort((MangaChapter a, MangaChapter b) => a.number.compareTo(b.number));
    return chapters;
  }

  @override
  Future<MangaDetails> fetchDetails(String mangaId) async {
    final Map<String, Object?> work = await _work(mangaId);
    final String id = asString(work['id']).trim().isEmpty
        ? mangaId
        : asString(work['id']).trim();
    String title = cleanText(asString(work['title_ar']));
    final String titleEn = cleanText(asString(work['title_en']));
    if (title.isEmpty) title = titleEn;
    if (title.isEmpty) title = id;
    final String cover = _coverOf(work);
    final List<MangaChapter> chapters = await _loadChapters(id);
    return MangaDetails(
      id: id,
      title: title,
      alternativeTitle: titleEn.isNotEmpty && titleEn != title ? titleEn : '',
      coverUrl: cover,
      backgroundUrl: cover,
      rating: normalizeRating(asDouble(work['rating_avg']), max: 10),
      releaseYear: asInt(work['release_year']) ?? 0,
      status: parseStatus(work['status']) ?? MangaStatus.ongoing,
      genres: _genresOf(work),
      description: asString(work['synopsis']).trim(),
      author: cleanText(asString(work['author_or_studio'])),
      artist: '',
      publisher: '',
      chapters: chapters,
    );
  }

  @override
  Future<MangaMeta?> fetchMeta(String mangaId) async {
    final Map<String, Object?> work = await _work(mangaId);
    final String id = asString(work['id']).trim().isEmpty
        ? mangaId
        : asString(work['id']).trim();
    final List<Map<String, Object?>> latestRows = await _query(
      'chapters',
      <String, String>{
        'select': 'chapter_number,created_at,publish_at',
        'work_id': 'eq.$id',
        'order': 'chapter_number.desc',
        'limit': '1',
      },
    );
    double? latest;
    DateTime? newest = parseSourceDate(work['updated_at']);
    if (latestRows.isNotEmpty) {
      final Map<String, Object?> row = latestRows.first;
      latest = parseChapterNumber(row['chapter_number']);
      final DateTime? date =
          parseSourceDate(row['publish_at']) ?? parseSourceDate(row['created_at']);
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    String title = cleanText(asString(work['title_ar']));
    if (title.isEmpty) title = cleanText(asString(work['title_en']));
    if (title.isEmpty) title = id;
    final String cover = _coverOf(work);
    final int? year = asInt(work['release_year']);
    return MangaMeta(
      id: id,
      title: title,
      coverUrl: cover.isEmpty ? null : cover,
      genres: _genresOf(work),
      status: parseStatus(work['status']),
      rating: normalizeRating(asDouble(work['rating_avg']), max: 10),
      releaseYear: year != null && year > 0 ? year : null,
      chapterCount: asInt(work['chapters_count']),
      latestChapter: latest,
      updatedAt: newest,
    );
  }

  @override
  Future<List<MangaChapter>> fetchChapters(String mangaId) async {
    final Map<String, Object?> work = await _work(mangaId);
    final String id = asString(work['id']).trim().isEmpty
        ? mangaId
        : asString(work['id']).trim();
    return _loadChapters(id);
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
    String? chapterId = _chapterIds[key];
    if (chapterId == null) {
      await fetchChapters(mangaId);
      chapterId = _chapterIds[key];
    }
    if (chapterId == null) {
      throw const SourceException('Chapter not found');
    }
    final List<Map<String, Object?>> rows = await _query(
      'chapters',
      <String, String>{
        'select': 'pages,page_dims',
        'id': 'eq.$chapterId',
        'limit': '1',
      },
    );
    if (rows.isEmpty) throw const SourceException('Chapter not found');
    final Map<String, Object?> row = rows.first;
    final Map<String, Object?>? dims = asMap(row['page_dims']);
    final List<String> urls = <String>[];
    for (final Object? entry in asList(row['pages'])) {
      final String url = _mirrorUrl(asString(entry));
      if (url.isEmpty || urls.contains(url)) continue;
      urls.add(url);
    }
    if (urls.isEmpty) {
      throw const SourceException('No pages found');
    }
    return <ReaderPage>[
      for (final String url in urls)
        ReaderPage(
          url: url,
          width: _dimension(dims?[url], true),
          height: _dimension(dims?[url], false),
          headers: imageHeaders,
        ),
    ];
  }

  int? _dimension(Object? value, bool width) {
    final String raw = asString(value).trim().toLowerCase();
    final List<String> parts = raw.split('x');
    if (parts.length != 2) return null;
    final double? parsed = double.tryParse(parts[width ? 0 : 1].trim());
    return parsed?.round();
  }
}
