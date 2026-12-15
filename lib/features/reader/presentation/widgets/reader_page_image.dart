import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/storage/source_image_provider.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/reader_aspect_cache.dart';
import '../../domain/reader_page.dart';
import '../reader_metrics.dart';
import '../reader_palette.dart';

/// One page image. The box height comes from the real image ratio, so pages
/// never overlap and no part of the art is cut.
class ReaderPageImage extends ConsumerStatefulWidget {
  const ReaderPageImage({
    required this.page,
    required this.metrics,
    required this.palette,
    this.pageNumber = 0,
    this.pageCount = 0,
    this.forcedHeight,
    this.boxFit,
    super.key,
  });

  final ReaderPage page;
  final ReaderMetrics metrics;
  final ReaderPalette palette;
  final int pageNumber;
  final int pageCount;

  /// Pinned height of the paged mode.
  final double? forcedHeight;

  /// Overrides the fit of the reader settings, used by the paged mode.
  final BoxFit? boxFit;

  @override
  ConsumerState<ReaderPageImage> createState() => _ReaderPageImageState();
}

class _ReaderPageImageState extends ConsumerState<ReaderPageImage> {
  int _attempt = 0;
  bool _resolved = false;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  String get _url => widget.page.url;
  bool get _local => _url.startsWith('/');

  /// Same resized provider the page widget uses, so watching the size is a
  /// cache hit after the prefetch instead of a second download.
  ImageProvider<Object> get _provider {
    final ImageProvider<Object> base = sourcePageProvider(
      url: _url,
      headers: widget.page.headers,
    );
    return ResizeImage.resizeIfNeeded(
      widget.metrics.memCacheWidth(widget.page),
      null,
      base,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolved) return;
    _resolved = true;
    _watchSize();
  }

  /// Reads the decoded size once, so the reserved height can be corrected.
  void _watchSize() {
    final ImageStream stream = _provider.resolve(
      createLocalImageConfiguration(context),
    );
    final ImageStreamListener listener = ImageStreamListener((
      ImageInfo info,
      bool synchronous,
    ) {
      if (!mounted) return;
      final double aspect = info.image.width / info.image.height;
      ref.read(readerAspectCacheProvider).remember(_url, aspect);
    }, onError: (Object error, StackTrace? stack) {});
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  @override
  void dispose() {
    final ImageStreamListener? listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double? cached = ref.watch(readerAspectCacheProvider).aspectOf(_url);
    final bool known = cached != null;
    final double height =
        widget.forcedHeight ??
        widget.metrics.heightOf(widget.page, aspect: cached);
    final int memWidth = widget.metrics.memCacheWidth(widget.page);
    final BoxFit fit = widget.boxFit ?? widget.metrics.boxFit;

    final Widget loader = _PageLoading(
      palette: widget.palette,
      pageNumber: widget.pageNumber,
      pageCount: widget.pageCount,
    );

    if (!known) {
      // A ratio is not known yet: reserve a neutral box and show the loader.
      // The image is only drawn once its true height is known.
      return RepaintBoundary(
        child: SizedBox(height: height, width: double.infinity, child: loader),
      );
    }

    final bool overlay = hasOverlayUrl(_url);
    final Widget picture = overlay
        ? Image(
            image: _provider,
            key: ValueKey<String>('$_url#$_attempt'),
            fit: fit,
            alignment: Alignment.topCenter,
            width: double.infinity,
            height: height,
            gaplessPlayback: true,
            frameBuilder:
                (
                  BuildContext context,
                  Widget child,
                  int? frame,
                  bool synchronous,
                ) {
                  if (frame == null) return loader;
                  return AnimatedOpacity(
                    opacity: 1,
                    duration: const Duration(milliseconds: 180),
                    child: child,
                  );
                },
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stack) =>
                    _PageError(
                      palette: widget.palette,
                      onRetry: () => setState(() => _attempt++),
                    ),
          )
        : _local
        ? Image.file(
            File(_url),
            key: ValueKey<String>('$_url#$_attempt'),
            fit: fit,
            alignment: Alignment.topCenter,
            cacheWidth: memWidth,
            gaplessPlayback: true,
            frameBuilder:
                (
                  BuildContext context,
                  Widget child,
                  int? frame,
                  bool synchronous,
                ) {
                  if (frame == null) return loader;
                  return AnimatedOpacity(
                    opacity: 1,
                    duration: const Duration(milliseconds: 180),
                    child: child,
                  );
                },
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stack) =>
                    _PageError(
                      palette: widget.palette,
                      onRetry: () => setState(() => _attempt++),
                    ),
          )
        : CachedNetworkImage(
            key: ValueKey<String>('$_url#$_attempt'),
            imageUrl: _url,
            httpHeaders: widget.page.headers,
            fit: fit,
            alignment: Alignment.topCenter,
            memCacheWidth: memWidth,
            width: double.infinity,
            height: height,
            fadeInDuration: const Duration(milliseconds: 180),
            progressIndicatorBuilder:
                (BuildContext context, String url, DownloadProgress progress) =>
                    _PageLoading(
                      palette: widget.palette,
                      pageNumber: widget.pageNumber,
                      pageCount: widget.pageCount,
                      progress: progress.progress,
                    ),
            errorWidget: (BuildContext context, String url, Object error) =>
                _PageError(
                  palette: widget.palette,
                  onRetry: () => setState(() => _attempt++),
                ),
          );

    return RepaintBoundary(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: _tile(picture, height),
      ),
    );
  }

  /// Very long webtoon strips are painted in bands, so no single layer gets
  /// too tall for the GPU. The bands touch exactly, with no seams.
  Widget _tile(Widget picture, double height) {
    const double maxSlice = 2048;
    if (height <= 4096) return picture;
    final int count = (height / maxSlice).ceil().clamp(2, 40);
    final double slice = height / count;
    return Column(
      children: <Widget>[
        for (int index = 0; index < count; index++)
          ClipRect(
            child: SizedBox(
              height: slice,
              width: double.infinity,
              child: OverflowBox(
                maxHeight: height,
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: Offset(0, -index * slice),
                  child: SizedBox(
                    height: height,
                    width: double.infinity,
                    child: picture,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Thin ring, page number and a surface tint that follows the reader theme.
class _PageLoading extends StatelessWidget {
  const _PageLoading({
    required this.palette,
    required this.pageNumber,
    required this.pageCount,
    this.progress,
  });

  final ReaderPalette palette;
  final int pageNumber;
  final int pageCount;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final double? value = progress;
    return ColoredBox(
      color: palette.background,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                value: value != null && value > 0 && value < 1 ? value : null,
                strokeWidth: 2,
                color: palette.foreground.withValues(alpha: 0.55),
                backgroundColor: palette.foreground.withValues(alpha: 0.08),
              ),
            ),
            if (pageNumber > 0) ...<Widget>[
              const SizedBox(height: AppSizes.sm),
              Text(
                context.l10n.readerPageProgress(pageNumber, pageCount),
                style: AppTextStyles.label.copyWith(
                  fontSize: 11,
                  color: palette.subtle,
                ),
              ),
            ],
          ],
        ),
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
      color: palette.background,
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
