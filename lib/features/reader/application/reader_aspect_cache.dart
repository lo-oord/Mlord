import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/preferences_provider.dart';

/// Remembers the real width/height ratio of every page image.
///
/// The reserved height of a page comes from this ratio, so the list never
/// changes its layout after the image is decoded. The map is written to disk,
/// so a second visit already has exact heights.
class ReaderAspectCache extends ChangeNotifier {
  ReaderAspectCache(this._prefs) {
    _load();
  }

  static const String _key = 'reader.pageAspects';
  static const int _maxEntries = 600;

  final SharedPreferences _prefs;
  final Map<String, double> _aspects = <String, double>{};
  bool _dirty = false;

  double? aspectOf(String url) => _aspects[url];

  Future<void> clear() async {
    _aspects.clear();
    _dirty = false;
    await _prefs.remove(_key);
    notifyListeners();
  }

  void remember(String url, double aspect) {
    if (aspect <= 0 || aspect.isNaN || aspect.isInfinite) return;
    final double? current = _aspects[url];
    if (current != null && (current - aspect).abs() < 0.001) return;
    _aspects[url] = aspect;
    _dirty = true;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_dirty) _flush();
    super.dispose();
  }

  void _load() {
    final String? raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final Map<String, dynamic> json = jsonDecode(raw) as Map<String, dynamic>;
      for (final MapEntry<String, dynamic> entry in json.entries) {
        final double? value = (entry.value as num?)?.toDouble();
        if (value != null && value > 0) _aspects[entry.key] = value;
      }
    } on Object {
      // Ignore a cache written by an older version.
    }
  }

  void _flush() {
    if (_aspects.length > _maxEntries) {
      final List<MapEntry<String, double>> entries = _aspects.entries.toList();
      _aspects
        ..clear()
        ..addEntries(entries.sublist(entries.length - _maxEntries));
    }
    _prefs.setString(_key, jsonEncode(_aspects));
    _dirty = false;
  }
}

final Provider<ReaderAspectCache> readerAspectCacheProvider =
    Provider<ReaderAspectCache>((Ref ref) {
      final ReaderAspectCache cache = ReaderAspectCache(
        ref.watch(sharedPreferencesProvider),
      );
      ref.onDispose(cache.dispose);
      return cache;
    });
