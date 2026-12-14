import 'package:material_ui/material_ui.dart';

import '../../settings/domain/app_settings.dart';
import '../domain/reader_page.dart';

/// Sizes every reader page before its image arrives, so nothing moves later.
class ReaderMetrics {
  const ReaderMetrics({
    required this.size,
    required this.pixelRatio,
    required this.fit,
  });

  final Size size;
  final double pixelRatio;
  final ReaderImageFit fit;

  static const double dividerHeight = 56;

  /// Height of one page. [aspect] is the real width/height of the image when
  /// it is known, so the box matches the pixels and nothing is cropped.
  double heightOf(ReaderPage page, {double? aspect}) {
    final double ratio = aspect ?? page.aspectRatio;
    switch (fit) {
      case ReaderImageFit.fitWidth:
        return size.width / ratio;
      case ReaderImageFit.fitHeight:
        return size.height;
      case ReaderImageFit.original:
        if (aspect != null) return size.width / ratio;
        final double height = (page.height ?? 1200) / pixelRatio;
        return height.clamp(size.height * 0.4, size.height * 3).toDouble();
    }
  }

  BoxFit get boxFit => switch (fit) {
    ReaderImageFit.fitWidth => BoxFit.fitWidth,
    ReaderImageFit.fitHeight => BoxFit.contain,
    ReaderImageFit.original => BoxFit.contain,
  };

  int memCacheWidth(ReaderPage page) {
    final double target = fit == ReaderImageFit.original
        ? (page.width?.toDouble() ?? size.width * pixelRatio)
        : size.width;
    return (target * pixelRatio).round().clamp(320, 2000).toInt();
  }
}
