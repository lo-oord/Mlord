import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/manga_chapter.dart';
import '../domain/manga_details.dart';

/// Keeps the parsed details for twelve hours, so a second visit opens at once.
class MangaDetailsCache {
  MangaDetailsCache(this._prefs);

  static const Duration ttl = Duration(hours: 12);
  static const int maxEntries = 60;
  static const String _prefix = 'details.cache.';

  final SharedPreferences _prefs;
  final Map<String, String> _lastData = <String, String>{};

  MangaDetails? read(String mangaId) {
    final String? raw = _prefs.getString('$_prefix$mangaId');
    if (raw == null) return null;
    try {
      final Map<String, Object?> json =
          (jsonDecode(raw) as Map<String, dynamic>).cast<String, Object?>();
      final int at = (json['at'] as num?)?.toInt() ?? 0;
      final DateTime saved = DateTime.fromMillisecondsSinceEpoch(at);
      if (DateTime.now().difference(saved) > ttl) {
        _prefs.remove('$_prefix$mangaId');
        return null;
      }
      final Map<String, Object?> data = (json['data']! as Map<String, dynamic>)
          .cast<String, Object?>();
      return _fromJson(data);
    } on Object {
      return null;
    }
  }

  Future<void> write(String key, MangaDetails details) async {
    final String data = jsonEncode(_toJson(details));
    final String? existing = _prefs.getString('$_prefix$key');
    if (existing != null) {
      try {
        final Map<String, dynamic> json =
            jsonDecode(existing) as Map<String, dynamic>;
        if (jsonEncode(json['data']) == data) {
          _lastData[key] = data;
          return;
        }
      } on Object {
        // A broken row is simply rewritten below.
      }
    }
    if (_lastData[key] == data && existing != null) return;
    _lastData[key] = data;
    final int now = DateTime.now().millisecondsSinceEpoch;
    await _prefs.setString(
      '$_prefix$key',
      jsonEncode(<String, Object?>{'at': now, 'data': _toJson(details)}),
    );
    await _trim(now);
  }

  /// Removes expired rows and keeps the newest [maxEntries] records.
  Future<void> _trim(int now) async {
    final List<({String key, int at})> alive = <({String key, int at})>[];
    for (final String key in _prefs.getKeys().toList()) {
      if (!key.startsWith(_prefix)) continue;
      final String? raw = _prefs.getString(key);
      if (raw == null) continue;
      try {
        final int at =
            ((jsonDecode(raw) as Map<String, dynamic>)['at'] as num?)
                ?.toInt() ??
            0;
        if (at == 0 || now - at > ttl.inMilliseconds) {
          await _prefs.remove(key);
          _lastData.remove(key.substring(_prefix.length));
        } else {
          alive.add((key: key, at: at));
        }
      } on Object {
        await _prefs.remove(key);
      }
    }
    if (alive.length <= maxEntries) return;
    alive.sort(
      (({String key, int at}) a, ({String key, int at}) b) =>
          a.at.compareTo(b.at),
    );
    final int extra = alive.length - maxEntries;
    for (int index = 0; index < extra; index++) {
      await _prefs.remove(alive[index].key);
      _lastData.remove(alive[index].key.substring(_prefix.length));
    }
  }

  Future<void> clear() async {
    for (final String key in _prefs.getKeys().toList()) {
      if (key.startsWith(_prefix)) await _prefs.remove(key);
    }
    _lastData.clear();
  }

  Map<String, Object?> _toJson(MangaDetails details) {
    return <String, Object?>{
      'id': details.id,
      'title': details.title,
      'alternativeTitle': details.alternativeTitle,
      'coverUrl': details.coverUrl,
      'backgroundUrl': details.backgroundUrl,
      'rating': details.rating,
      'releaseYear': details.releaseYear,
      'status': details.status.name,
      'genres': details.genres,
      'description': details.description,
      'author': details.author,
      'artist': details.artist,
      'publisher': details.publisher,
      'chapters': <Object?>[
        for (final MangaChapter chapter in details.chapters)
          <String, Object?>{
            'number': chapter.number,
            'title': chapter.title,
            'publishedAt': chapter.publishedAt?.millisecondsSinceEpoch,
          },
      ],
    };
  }

  MangaDetails _fromJson(Map<String, Object?> json) {
    return MangaDetails(
      id: json['id']! as String,
      title: json['title']! as String,
      alternativeTitle: json['alternativeTitle'] as String? ?? '',
      coverUrl: json['coverUrl'] as String? ?? '',
      backgroundUrl: json['backgroundUrl'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      releaseYear: (json['releaseYear'] as num?)?.toInt() ?? 0,
      status: MangaStatus.values.firstWhere(
        (MangaStatus value) => value.name == json['status'],
        orElse: () => MangaStatus.ongoing,
      ),
      genres: <String>[
        for (final Object? value
            in (json['genres'] as List<dynamic>? ?? const <dynamic>[]))
          if (value is String) value,
      ],
      description: json['description'] as String? ?? '',
      author: json['author'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      publisher: json['publisher'] as String? ?? '',
      chapters: <MangaChapter>[
        for (final Object? value
            in (json['chapters'] as List<dynamic>? ?? const <dynamic>[]))
          if (value is Map)
            MangaChapter(
              number: (value['number'] as num?)?.toDouble() ?? 0,
              title: value['title'] as String?,
              publishedAt: value['publishedAt'] == null
                  ? null
                  : DateTime.fromMillisecondsSinceEpoch(
                      (value['publishedAt']! as num).toInt(),
                    ),
            ),
      ],
    );
  }
}
