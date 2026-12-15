import 'dart:async';
import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../core/domain/manga_status.dart';
import '../domain/source_exception.dart';

/// Shared HTTP helpers for every built-in source.
///
/// One gate per source keeps at most three requests in flight, so the app
/// never floods a site. Every call retries a transient failure twice with a
/// short back-off and a fixed timeout.
class SourceHttp {
  SourceHttp(this.sourceId, {http.Client? client})
    : _client = client ?? http.Client();

  final String sourceId;
  final http.Client _client;

  static const int _maxConcurrent = 3;
  static const int _attempts = 3;
  static const Duration _timeout = Duration(seconds: 20);
  static final Map<String, _Gate> _gates = <String, _Gate>{};

  _Gate get _gate => _gates.putIfAbsent(sourceId, _Gate.new);

  Future<http.Response> get(Uri uri, {Map<String, String>? headers}) {
    return _gate.run(() => _send(
      () => _client.get(uri, headers: headers),
      uri,
    ));
  }

  Future<http.Response> postJson(
    Uri uri,
    Object body, {
    Map<String, String>? headers,
  }) {
    final String payload = body is String ? body : jsonEncode(body);
    return _gate.run(() => _send(
      () => _client.post(
        uri,
        headers: <String, String>{
          ...?headers,
          'Content-Type': 'application/json',
        },
        body: payload,
      ),
      uri,
    ));
  }

  Future<Map<String, Object?>> getJson(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    final http.Response response = await get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw SourceException('HTTP ${response.statusCode}');
    }
    final Object? decoded = _decodeJson(response);
    final Map<String, Object?>? map = asMap(decoded);
    if (map == null) throw const SourceException('Unexpected JSON shape');
    return map;
  }

  Future<Object?> getJsonValue(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    final http.Response response = await get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw SourceException('HTTP ${response.statusCode}');
    }
    return _decodeJson(response);
  }

  Future<http.Response> _send(
    Future<http.Response> Function() request,
    Uri uri,
  ) async {
    Object? lastError;
    for (int attempt = 0; attempt < _attempts; attempt++) {
      try {
        final http.Response response = await request().timeout(_timeout);
        if (response.statusCode != 429 && response.statusCode < 500) {
          return response;
        }
        lastError = SourceException('HTTP ${response.statusCode}');
      } on Object catch (error) {
        lastError = error;
      }
      if (attempt < _attempts - 1) {
        await Future<void>.delayed(
          Duration(milliseconds: 400 * (1 << attempt)),
        );
      }
    }
    if (lastError is SourceException) throw lastError;
    throw SourceException('$lastError');
  }

  Object? _decodeJson(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on Object {
      // Some endpoints send a byte order mark.
      try {
        return jsonDecode(
          utf8.decode(response.bodyBytes).replaceFirst('\uFEFF', ''),
        );
      } on Object {
        throw const SourceException('Invalid JSON');
      }
    }
  }
}

class _Gate {
  int _running = 0;
  final List<Completer<void>> _waiting = <Completer<void>>[];

  Future<T> run<T>(Future<T> Function() action) async {
    if (_running >= SourceHttp._maxConcurrent) {
      final Completer<void> waiter = Completer<void>();
      _waiting.add(waiter);
      await waiter.future;
    }
    _running++;
    try {
      return await action();
    } finally {
      _running--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }
}

/// Headers every JSON or HTML request of a source uses.
Map<String, String> sourceHeaders({String? referer, bool xhr = false}) {
  return <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36',
    'Accept':
        xhr
            ? 'application/json, text/plain, */*'
            : 'text/html,application/xhtml+xml,application/xml;q=0.9,'
                  'image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'ar,en-US;q=0.9,en;q=0.8',
    if (referer != null && referer.isNotEmpty) 'Referer': referer,
  };
}

// ============================== JSON helpers ==============================

Map<String, Object?>? asMap(Object? value) {
  if (value is Map) {
    return value.map(
      (Object? key, Object? item) => MapEntry<String, Object?>('$key', item),
    );
  }
  return null;
}

List<Object?> asList(Object? value) {
  if (value is List) return value.cast<Object?>();
  return const <Object?>[];
}

String asString(Object? value) {
  if (value == null) return '';
  if (value is String) return value;
  if (value is num || value is bool) return '$value';
  return '';
}

int? asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? asDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

bool asBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final String text = value.toLowerCase().trim();
    return text == 'true' || text == '1';
  }
  return false;
}

// ============================== Text helpers ==============================

String cleanText(String value) {
  return value
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String htmlToText(String html) {
  if (html.trim().isEmpty) return '';
  final String withBreaks = html
      .replaceAll(RegExp(r'<\s*br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(r'</\s*(p|div|li|h[1-6])\s*>', caseSensitive: false),
        '\n',
      );
  String text;
  try {
    text = html_parser.parseFragment(withBreaks).text ?? '';
  } on Object {
    text = cleanText(withBreaks);
  }
  return text
      .replaceAll('\u00a0', ' ')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

String resolveUrl(String baseUrl, String value) {
  final String raw = value.trim();
  if (raw.isEmpty) return '';
  if (raw.startsWith('data:')) return '';
  final Uri? base = Uri.tryParse(baseUrl);
  final Uri? uri = Uri.tryParse(raw);
  if (uri == null) return '';
  if (uri.hasScheme) return raw.replaceAll(' ', '%20');
  if (raw.startsWith('//')) return '${base?.scheme ?? 'https'}:$raw';
  return (base?.resolve(raw) ?? uri).toString().replaceAll(' ', '%20');
}

// ============================== Date helpers ==============================

DateTime? parseSourceDate(Object? value) {
  if (value == null) return null;
  if (value is num) {
    if (value <= 0) return null;
    final int millis = value < 100000000000
        ? value.toInt() * 1000
        : value.toInt();
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toLocal();
  }
  final String raw = value.toString().trim();
  if (raw.isEmpty) return null;
  final int? seconds = int.tryParse(raw);
  if (seconds != null) return parseSourceDate(seconds);
  final DateTime? parsed = DateTime.tryParse(raw);
  return parsed?.toLocal();
}

/// Parses dates like `03 Dec. 2026`, `December 3, 2026` and Arabic month
/// names, then falls back to [parseSourceDate].
DateTime? parseLooseDate(Object? value) {
  final DateTime? direct = parseSourceDate(value);
  if (direct != null) return direct;
  String text = asString(value).trim();
  if (text.isEmpty) return null;
  text = text
      .replaceAll('٠', '0')
      .replaceAll('١', '1')
      .replaceAll('٢', '2')
      .replaceAll('٣', '3')
      .replaceAll('٤', '4')
      .replaceAll('٥', '5')
      .replaceAll('٦', '6')
      .replaceAll('٧', '7')
      .replaceAll('٨', '8')
      .replaceAll('٩', '9');
  const Map<String, int> months = <String, int>{
    'jan': 1, 'january': 1, 'يناير': 1, 'كانون الثاني': 1,
    'feb': 2, 'february': 2, 'فبراير': 2, 'شباط': 2,
    'mar': 3, 'march': 3, 'مارس': 3, 'آذار': 3,
    'apr': 4, 'april': 4, 'أبريل': 4, 'ابريل': 4, 'نيسان': 4,
    'may': 5, 'مايو': 5, 'أيار': 5, 'ايار': 5,
    'jun': 6, 'june': 6, 'يونيو': 6, 'حزيران': 6,
    'jul': 7, 'july': 7, 'يوليو': 7, 'تموز': 7,
    'aug': 8, 'august': 8, 'أغسطس': 8, 'اغسطس': 8, 'آب': 8,
    'sep': 9, 'sept': 9, 'september': 9, 'سبتمبر': 9, 'أيلول': 9, 'ايلول': 9,
    'oct': 10, 'october': 10, 'أكتوبر': 10, 'اكتوبر': 10, 'تشرين الأول': 10,
    'nov': 11, 'november': 11, 'نوفمبر': 11, 'تشرين الثاني': 11,
    'dec': 12, 'december': 12, 'ديسمبر': 12, 'كانون الأول': 12,
  };
  int? monthFrom(String raw) {
    final String key = raw.replaceAll('.', '').trim().toLowerCase();
    return months[key];
  }

  // 03 Dec. 2026 / 3 ديسمبر 2026
  RegExpMatch? match = RegExp(
    r'(\d{1,2})\s+([\p{L}.]+)\s+(\d{4})',
    unicode: true,
  ).firstMatch(text);
  if (match != null) {
    final int? month = monthFrom(match.group(2)!);
    if (month != null) {
      return DateTime.tryParse(
        '${match.group(3)}-${month.toString().padLeft(2, '0')}-${match.group(1)!.padLeft(2, '0')}',
      );
    }
  }
  // December 3, 2026 / ديسمبر 3, 2026
  match = RegExp(
    r'([\p{L}.]+)\s+(\d{1,2}),?\s+(\d{4})',
    unicode: true,
  ).firstMatch(text);
  if (match != null) {
    final int? month = monthFrom(match.group(1)!);
    if (month != null) {
      return DateTime.tryParse(
        '${match.group(3)}-${month.toString().padLeft(2, '0')}-${match.group(2)!.padLeft(2, '0')}',
      );
    }
  }
  // 2026-12-03 or 03/12/2026
  match = RegExp(r'(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(text);
  if (match != null) {
    return DateTime.tryParse(
      '${match.group(1)}-${match.group(2)!.padLeft(2, '0')}-${match.group(3)!.padLeft(2, '0')}',
    );
  }
  match = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(text);
  if (match != null) {
    return DateTime.tryParse(
      '${match.group(3)}-${match.group(2)!.padLeft(2, '0')}-${match.group(1)!.padLeft(2, '0')}',
    );
  }
  return null;
}

// ============================== Value helpers ==============================

MangaStatus? parseStatus(Object? value) {
  final String text = asString(value).trim().toLowerCase();
  if (text.isEmpty) return null;
  if (text == '79') return MangaStatus.ongoing;
  if (text == '80') return MangaStatus.completed;
  if (text == '81') return MangaStatus.hiatus;
  if (text.contains('completed') ||
      text.contains('مكتمل') ||
      text.contains('منته')) {
    return MangaStatus.completed;
  }
  if (text.contains('hiatus') ||
      text.contains('paused') ||
      text.contains('cancelled') ||
      text.contains('canceled') ||
      text.contains('dropped') ||
      text.contains('متوقف') ||
      text.contains('متروك') ||
      text.contains('ملغ')) {
    return MangaStatus.hiatus;
  }
  if (text.contains('ongoing') ||
      text.contains('coming_soon') ||
      text.contains('mass_released') ||
      text.contains('مستمر') ||
      text.contains('يعمل')) {
    return MangaStatus.ongoing;
  }
  return null;
}

/// Turns a score out of [max] into the five point scale of the app.
double normalizeRating(double? value, {double max = 5}) {
  if (value == null || value <= 0) return 0;
  final double scaled = max == 5 ? value : value * 5 / max;
  return scaled.clamp(0, 5).toDouble();
}

String chapterNumberText(double number) {
  if (number == number.roundToDouble()) return '${number.toInt()}';
  return number.toString();
}

double? parseChapterNumber(Object? value) {
  if (value is num) return value.toDouble();
  final String raw = asString(value).trim();
  if (raw.isEmpty) return null;
  final String text = raw
      .replaceAll('٠', '0')
      .replaceAll('١', '1')
      .replaceAll('٢', '2')
      .replaceAll('٣', '3')
      .replaceAll('٤', '4')
      .replaceAll('٥', '5')
      .replaceAll('٦', '6')
      .replaceAll('٧', '7')
      .replaceAll('٨', '8')
      .replaceAll('٩', '9')
      .replaceAll('٫', '.');
  final RegExpMatch? match = RegExp(r'\d+(?:\.\d+)?').firstMatch(text);
  if (match == null) return null;
  return double.tryParse(match.group(0)!);
}

String safeIdFromUrl(String url) {
  final Uri? uri = Uri.tryParse(url);
  final String path = uri?.path ?? url;
  final List<String> parts = path
      .split('/')
      .where((String part) => part.isNotEmpty)
      .toList(growable: false);
  return parts.isEmpty ? '' : parts.last;
}
