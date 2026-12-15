/// One page image of a chapter.
class ReaderPage {
  const ReaderPage({
    required this.url,
    this.width,
    this.height,
    this.headers,
  });

  final String url;

  /// Headers the image host needs, from the source that owns the work.
  final Map<String, String>? headers;

  /// Pixel size when the source knows it. Used to reserve the page height.
  final int? width;
  final int? height;

  /// Width divided by height, with a calm default for unknown sizes.
  double get aspectRatio {
    final int? w = width;
    final int? h = height;
    if (w == null || h == null || w <= 0 || h <= 0) return 0.68;
    return w / h;
  }
}
