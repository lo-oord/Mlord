import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;

/// True when the URL points to an AVIF image, which Flutter only decodes on
/// some Android versions, so the bundled libavif decoder is used instead.
bool isAvifUrl(String url) {
  if (url.startsWith('/')) return false;
  final Uri? uri = Uri.tryParse(url);
  if (uri == null) return false;
  return uri.path.toLowerCase().endsWith('.avif');
}

/// True when a page URL carries a translated text overlay in its fragment.
bool hasOverlayUrl(String url) {
  if (url.startsWith('/')) return false;
  final Uri? uri = Uri.tryParse(url);
  if (uri == null) return false;
  return Uri.decodeComponent(uri.fragment).startsWith('[');
}

/// The image provider a reader page uses: local file, plain network image or
/// a page image with the source's text overlay painted over it.
ImageProvider<Object> sourcePageProvider({
  required String url,
  Map<String, String>? headers,
}) {
  if (url.startsWith('/')) return FileImage(File(url));
  if (hasOverlayUrl(url)) {
    return OverlayImageProvider(url: url, headers: headers);
  }
  if (isAvifUrl(url)) {
    return NetworkAvifImage(url, headers: headers);
  }
  return CachedNetworkImageProvider(url, headers: headers);
}

/// Draws translated bubbles over a page image, on the exact image size.
///
/// The bubble coordinates are in image pixels, so the result never shifts or
/// crops the art. An unreadable overlay falls back to the plain image.
class OverlayImageProvider extends ImageProvider<OverlayImageProvider> {
  OverlayImageProvider({required this.url, this.headers});

  final String url;
  final Map<String, String>? headers;

  @override
  Future<OverlayImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<OverlayImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    OverlayImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(_load());
  }

  Future<ImageInfo> _load() async {
    final Uri uri = Uri.parse(url);
    final List<Map<String, Object?>> overlays = _parseOverlays(
      uri.fragment,
    );
    final String plainUrl = uri.removeFragment().toString();
    final http.Response response = await http
        .get(Uri.parse(plainUrl), headers: headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
      throw StateError('Image HTTP ${response.statusCode}');
    }
    final Uint8List bytes = response.bodyBytes;
    final ui.Codec codec = await ui.instantiateImageCodec(bytes);
    final ui.FrameInfo frame = await codec.getNextFrame();
    final ui.Image image = frame.image;
    codec.dispose();
    if (overlays.isEmpty) return ImageInfo(image: image);
    try {
      final ui.Image composed = await _paintOverlays(image, overlays);
      image.dispose();
      return ImageInfo(image: composed);
    } on Object {
      return ImageInfo(image: image);
    }
  }

  List<Map<String, Object?>> _parseOverlays(String rawFragment) {
    try {
      Object? decoded;
      try {
        decoded = jsonDecode(rawFragment);
      } on Object {
        decoded = jsonDecode(Uri.decodeComponent(rawFragment));
      }
      if (decoded is! List) return const <Map<String, Object?>>[];
      return <Map<String, Object?>>[
        for (final Object? item in decoded)
          if (item is Map)
            item.map(
              (Object? key, Object? value) =>
                  MapEntry<String, Object?>('$key', value),
            ),
      ];
    } on Object {
      return const <Map<String, Object?>>[];
    }
  }

  Future<ui.Image> _paintOverlays(
    ui.Image base,
    List<Map<String, Object?>> overlays,
  ) async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    canvas.drawImage(base, ui.Offset.zero, ui.Paint());
    final double imageWidth = base.width.toDouble();
    final double imageHeight = base.height.toDouble();
    for (final Map<String, Object?> bubble in overlays) {
      _drawBubble(canvas, bubble, imageWidth, imageHeight);
    }
    final ui.Picture picture = recorder.endRecording();
    final ui.Image result = await picture.toImage(base.width, base.height);
    picture.dispose();
    return result;
  }

  void _drawBubble(
    ui.Canvas canvas,
    Map<String, Object?> bubble,
    double imageWidth,
    double imageHeight,
  ) {
    final String text = _str(bubble['text']);
    if (text.isEmpty) return;
    final double w = _num(bubble['w']);
    final double h = _num(bubble['h']);
    if (w <= 0 || h <= 0) return;
    final double left = math.min(imageWidth - w, _num(bubble['x'])).clamp(
      0,
      imageWidth,
    );
    final double top = math.min(imageHeight - h, _num(bubble['y'])).clamp(
      0,
      imageHeight,
    );
    final double boxWidth = math.min(imageWidth - left, w);
    final double boxHeight = math.min(imageHeight - top, h);
    if (boxWidth <= 0 || boxHeight <= 0) return;

    final double lineHeight = _num(bubble['line_height']) > 0
        ? _num(bubble['line_height'])
        : 1.2;
    final double maxWidth = math.max(1, boxWidth - 2);
    double size = math.max(1, _num(bubble['font_size_px']));
    final ui.Color fillColor = _parseColor(
      _str(bubble['color']),
      ui.Color(0xFF000000),
    );
    final String strokeText = _str(bubble['stroke_color']);
    final double strokeWidth = math.max(1, _num(bubble['stroke_width_px']));
    final bool hasStroke = strokeText.isNotEmpty && _num(bubble['stroke_width_px']) > 0;
    final ui.Color strokeColor = hasStroke
        ? _parseColor(strokeText, ui.Color(0xFF000000))
        : ui.Color(0xFF000000);
    final TextAlign align = switch (_str(bubble['text_align'])) {
      'left' => TextAlign.left,
      'right' => TextAlign.right,
      _ => TextAlign.center,
    };

    List<String> lines = _wrapLines(text, size, maxWidth);
    for (int pass = 0; pass < 2; pass++) {
      final double scale = _fitScale(
        lines,
        maxWidth,
        boxHeight,
        lineHeight,
        size,
      );
      if (scale >= 0.999) break;
      size = math.max(1, size * scale);
      lines = _wrapLines(text, size, maxWidth);
    }

    final double pitch = lineHeight * size;
    final double firstCenter =
        boxHeight / 2 - pitch * lines.length / 2 + pitch / 2;
    final double angle =
        (bubble['angle'] != null
            ? _num(bubble['angle'])
            : _num(bubble['rotate'])) *
        math.pi /
        180;

    canvas.save();
    canvas.translate(left, top);
    canvas.translate(boxWidth / 2, boxHeight / 2);
    canvas.rotate(angle);
    canvas.translate(-boxWidth / 2, -boxHeight / 2);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, boxWidth, boxHeight));

    for (int i = 0; i < lines.length; i++) {
      final double centerY = firstCenter + i * pitch;
      if (hasStroke) {
        _paintLine(
          canvas,
          lines[i],
          size,
          boxWidth,
          centerY,
          align,
          foreground: ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeJoin = ui.StrokeJoin.round
            ..strokeWidth = strokeWidth
            ..color = strokeColor,
        );
      }
      _paintLine(
        canvas,
        lines[i],
        size,
        boxWidth,
        centerY,
        align,
        foreground: null,
        color: fillColor,
      );
    }
    canvas.restore();
  }

  void _paintLine(
    ui.Canvas canvas,
    String line,
    double size,
    double boxWidth,
    double centerY,
    TextAlign align, {
    required ui.Paint? foreground,
    ui.Color? color,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: line,
        style: TextStyle(
          fontSize: size,
          color: foreground == null ? color : null,
          foreground: foreground,
          height: 1,
        ),
      ),
      textAlign: align,
      textDirection: ui.TextDirection.rtl,
      maxLines: 1,
    );
    painter.layout(minWidth: boxWidth, maxWidth: boxWidth);
    painter.paint(canvas, ui.Offset(0, centerY - painter.height / 2));
    painter.dispose();
  }

  List<String> _wrapLines(String text, double size, double maxWidth) {
    final List<String> result = <String>[];
    for (final String line in text.split('\n')) {
      if (_measure(line, size) <= maxWidth * 1.15 || !line.contains(' ')) {
        result.add(line);
        continue;
      }
      String current = '';
      for (final String word in line.split(' ')) {
        final String candidate = current.isEmpty ? word : '$current $word';
        if (current.isNotEmpty && _measure(candidate, size) > maxWidth) {
          result.add(current);
          current = word;
        } else {
          current = candidate;
        }
      }
      if (current.isNotEmpty) result.add(current);
    }
    return result;
  }

  double _fitScale(
    List<String> lines,
    double maxWidth,
    double boxHeight,
    double lineHeight,
    double size,
  ) {
    double widest = 0;
    for (final String line in lines) {
      widest = math.max(widest, _measure(line, size));
    }
    return math.min(
      1,
      math.min(
        maxWidth / math.max(1, widest),
        boxHeight / math.max(1, lineHeight * size * lines.length),
      ),
    );
  }

  double _measure(String text, double size) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontSize: size, height: 1)),
      textDirection: ui.TextDirection.rtl,
      maxLines: 1,
    );
    painter.layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  double _num(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  String _str(Object? value) => value == null ? '' : '$value';

  ui.Color _parseColor(String raw, ui.Color fallback) {
    final String text = raw.trim().replaceFirst('#', '');
    if (text.length == 6) {
      final int? value = int.tryParse(text, radix: 16);
      if (value != null) return ui.Color(0xFF000000 | value);
    } else if (text.length == 8) {
      final int? value = int.tryParse(text, radix: 16);
      if (value != null) return ui.Color(value);
    }
    return fallback;
  }

  @override
  int get hashCode => Object.hash(url, _headersHash);

  int get _headersHash {
    final Map<String, String>? map = headers;
    if (map == null || map.isEmpty) return 0;
    final List<String> keys = map.keys.toList()..sort();
    return Object.hashAll(<Object?>[
      for (final String key in keys) '$key:${map[key]}',
    ]);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OverlayImageProvider &&
        other.url == url &&
        other._headersHash == _headersHash;
  }
}
