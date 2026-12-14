import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../domain/reader_page.dart';
import '../reader_metrics.dart';
import '../reader_palette.dart';

/// One page image with a reserved height, a quiet shimmer and a retry card.
class ReaderPageImage extends StatefulWidget {
  const ReaderPageImage({
    required this.page,
    required this.height,
    required this.metrics,
    required this.palette,
    this.precacheUrls = const <String>[],
    this.boxFit,
    super.key,
  });

  final ReaderPage page;
  final double height;
  final ReaderMetrics metrics;
  final ReaderPalette palette;
  final List<String> precacheUrls;

  /// Overrides the fit of the reader settings, used by the paged mode.
  final BoxFit? boxFit;

  @override
  State<ReaderPageImage> createState() => _ReaderPageImageState();
}

class _ReaderPageImageState extends State<ReaderPageImage> {
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _precache();
    });
  }

  bool get _local => widget.page.url.startsWith('/');

  Future<void> _precache() async {
    if (_local) return;
    for (final String url in widget.precacheUrls) {
      try {
        await precacheImage(
          CachedNetworkImageProvider(
            url,
            maxWidth: widget.metrics.memCacheWidth(widget.page),
          ),
          context,
        );
      } catch (_) {
        // A page that fails to precache simply loads when it becomes visible.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final int memWidth = widget.metrics.memCacheWidth(widget.page);

    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: _local
            ? Image.file(
                File(widget.page.url),
                key: ValueKey<String>('${widget.page.url}#$_attempt'),
                fit: widget.boxFit ?? widget.metrics.boxFit,
                cacheWidth: memWidth,
                gaplessPlayback: true,
                errorBuilder:
                    (BuildContext context, Object error, StackTrace? stack) =>
                        _PageError(
                          palette: widget.palette,
                          onRetry: () => setState(() => _attempt++),
                        ),
              )
            : CachedNetworkImage(
                key: ValueKey<String>('${widget.page.url}#$_attempt'),
                imageUrl: widget.page.url,
                fit: widget.boxFit ?? widget.metrics.boxFit,
                memCacheWidth: memWidth,
                fadeInDuration: const Duration(milliseconds: 180),
                placeholder: (BuildContext context, String url) =>
                    _PagePlaceholder(palette: widget.palette),
                errorWidget: (BuildContext context, String url, Object error) =>
                    _PageError(
                      palette: widget.palette,
                      onRetry: () => setState(() => _attempt++),
                    ),
              ),
      ),
    );
  }
}

class _PagePlaceholder extends StatelessWidget {
  const _PagePlaceholder({required this.palette});

  final ReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ColoredBox(
        color: palette.foreground.withValues(alpha: 0.05),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PageError extends StatelessWidget {
  const _PageError({required this.palette, required this.onRetry});

  final ReaderPalette palette;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: palette.foreground.withValues(alpha: 0.04),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              PhosphorIconsRegular.imageBroken,
              size: 22,
              color: palette.subtle,
            ),
            const SizedBox(height: AppSizes.sm),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: palette.foreground,
                minimumSize: const Size(0, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                context.l10n.retry,
                style: AppTextStyles.label.copyWith(
                  fontSize: 12.5,
                  color: palette.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
