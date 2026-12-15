import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_image_cache.dart';

/// Owns the size report, the full clear and the periodic cleanup of every
/// cache layer. Downloads, library snapshots and settings are never touched.
class CacheMaintenance {
  CacheMaintenance(this._prefs);

  static const String _lastCleanupKey = 'cache.lastCleanup';
  static const Duration _cleanupInterval = Duration(hours: 24);
  static const String _detailsPrefix = 'details.cache.';
  static const int _detailsMaxEntries = 60;
  static const Duration _detailsTtl = Duration(hours: 12);
  static const String _metaKey = 'latest.meta';
  static const String _aspectsKey = 'reader.pageAspects';
  static const int _aspectsMaxEntries = 600;

  final SharedPreferences _prefs;

  Future<Directory> _imageDir(String name) async {
    final Directory temp = await getTemporaryDirectory();
    return Directory('${temp.path}/$name');
  }

  Future<int> _dirSize(Directory dir) async {
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final FileSystemEntity entity in dir.list(recursive: true)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  int _dataSize(String? raw) => raw == null ? 0 : utf8.encode(raw).length;

  Future<int> totalSizeBytes() async {
    final int images = await _dirSize(
      await _imageDir(AppImageCache.cacheKey),
    );
    int data = 0;
    for (final String key in _prefs.getKeys()) {
      if (key.startsWith(_detailsPrefix)) {
        data += _dataSize(_prefs.getString(key));
      }
    }
    data += _dataSize(_prefs.getString(_metaKey));
    data += _dataSize(_prefs.getString(_aspectsKey));
    return images + data;
  }

  Future<void> clearAll() async {
    await AppImageCache.manager.emptyCache();
    final Directory legacy = await _imageDir(AppImageCache.legacyCacheKey);
    if (await legacy.exists()) await legacy.delete(recursive: true);
    final List<String> keys = _prefs
        .getKeys()
        .where(
          (String key) =>
              key.startsWith(_detailsPrefix) ||
              key == _metaKey ||
              key == _aspectsKey,
        )
        .toList();
    for (final String key in keys) {
      await _prefs.remove(key);
    }
  }

  /// Runs the light cleanup at most once every 24 hours.
  Future<void> runIfDue({required int limitMb}) async {
    final int last = _prefs.getInt(_lastCleanupKey) ?? 0;
    final DateTime previous = DateTime.fromMillisecondsSinceEpoch(last);
    if (last != 0 && DateTime.now().difference(previous) < _cleanupInterval) {
      return;
    }
    await _prefs.setInt(_lastCleanupKey, DateTime.now().millisecondsSinceEpoch);
    await maintain(limitMb: limitMb);
  }

  Future<void> maintain({required int limitMb}) async {
    final Directory legacy = await _imageDir(AppImageCache.legacyCacheKey);
    if (await legacy.exists()) await legacy.delete(recursive: true);
    await _trimImages(limitMb);
    await _pruneDetails();
    await _trimAspects();
  }

  Future<void> _trimImages(int limitMb) async {
    final Directory dir = await _imageDir(AppImageCache.cacheKey);
    if (!await dir.exists()) return;
    final int maxBytes = limitMb * 1024 * 1024;
    final DateTime cutoff = DateTime.now().subtract(AppImageCache.stalePeriod);
    final List<({File file, DateTime time, int size})> entries =
        <({File file, DateTime time, int size})>[];
    await for (final FileSystemEntity entity in dir.list()) {
      if (entity is! File) continue;
      try {
        final FileStat stat = await entity.stat();
        entries.add((file: entity, time: stat.modified, size: stat.size));
      } on FileSystemException {
        // The file vanished while scanning; nothing to remove.
      }
    }
    entries.sort(
      (({File file, DateTime time, int size}) a,
       ({File file, DateTime time, int size}) b) =>
          a.time.compareTo(b.time),
    );
    int total = 0;
    for (final ({File file, DateTime time, int size}) entry in entries) {
      total += entry.size;
    }
    int count = entries.length;
    for (final ({File file, DateTime time, int size}) entry in entries) {
      if (count <= AppImageCache.maxFiles &&
          total <= maxBytes &&
          !entry.time.isBefore(cutoff)) {
        break;
      }
      try {
        await entry.file.delete();
        total -= entry.size;
        count--;
      } on FileSystemException {
        // Already removed by another cleanup or an active download.
      }
    }
  }

  Future<void> _pruneDetails() async {
    final DateTime now = DateTime.now();
    final List<({String key, int at})> alive = <({String key, int at})>[];
    for (final String key in _prefs.getKeys().toList()) {
      if (!key.startsWith(_detailsPrefix)) continue;
      final String? raw = _prefs.getString(key);
      if (raw == null) continue;
      try {
        final Map<String, dynamic> json =
            jsonDecode(raw) as Map<String, dynamic>;
        final int at = (json['at'] as num?)?.toInt() ?? 0;
        final DateTime saved = DateTime.fromMillisecondsSinceEpoch(at);
        if (at == 0 || now.difference(saved) > _detailsTtl) {
          await _prefs.remove(key);
        } else {
          alive.add((key: key, at: at));
        }
      } on Object {
        await _prefs.remove(key);
      }
    }
    if (alive.length <= _detailsMaxEntries) return;
    alive.sort(
      (({String key, int at}) a, ({String key, int at}) b) =>
          a.at.compareTo(b.at),
    );
    final int extra = alive.length - _detailsMaxEntries;
    for (int index = 0; index < extra; index++) {
      await _prefs.remove(alive[index].key);
    }
  }

  Future<void> _trimAspects() async {
    final String? raw = _prefs.getString(_aspectsKey);
    if (raw == null) return;
    try {
      final Map<String, dynamic> json = jsonDecode(raw) as Map<String, dynamic>;
      if (json.length <= _aspectsMaxEntries) return;
      final int extra = json.length - _aspectsMaxEntries;
      final Map<String, dynamic> kept = Map<String, dynamic>.fromEntries(
        json.entries.skip(extra),
      );
      await _prefs.setString(_aspectsKey, jsonEncode(kept));
    } on Object {
      await _prefs.remove(_aspectsKey);
    }
  }
}
