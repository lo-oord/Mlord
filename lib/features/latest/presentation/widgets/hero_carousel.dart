import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/domain/source_ref.dart';

/// Coverflow style carousel with autoplay that pauses while the user touches.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({
    required this.items,
    required this.currentIndex,
    required this.onIndexChanged,
    super.key,
  });

  final List<Manga> items;
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  static const Duration _autoplayInterval = Duration(seconds: 5);
  static const Duration _resumeDelay = Duration(seconds: 4);
  static const int _loopStart = 10000;

  late final PageController _controller = PageController(
    viewportFraction: AppSizes.heroViewportFraction,
    initialPage: _loopStart - (_loopStart % math.max(widget.items.length, 1)),
  );

  Timer? _autoplayTimer;
  Timer? _resumeTimer;

  @override
  void initState() {
    super.initState();
    _startAutoplay();
  }

  @override
  void didUpdateWidget(covariant HeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _startAutoplay();
    }
  }

  @override
  void dispose() {
    _autoplayTimer?.cancel();
    _resumeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startAutoplay() {
    _autoplayTimer?.cancel();
    if (widget.items.length < 2) return;
    _autoplayTimer = Timer.periodic(_autoplayInterval, (_) {
      if (!mounted || !_controller.hasClients) return;
      final double page = _controller.page ?? _loopStart.toDouble();
      _controller.animateToPage(
        page.round() + 1,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _pauseAutoplay() {
    _autoplayTimer?.cancel();
    _resumeTimer?.cancel();
  }

  void _scheduleResume() {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(_resumeDelay, _startAutoplay);
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double pageWidth = width * AppSizes.heroViewportFraction;
    final double coverHeight = pageWidth * 3 / 2;
    final int devicePixelRatio =
        MediaQuery.devicePixelRatioOf(context).round().clamp(1, 3);
    final int memCacheWidth = (pageWidth * devicePixelRatio).round();

    return Listener(
      onPointerDown: (_) => _pauseAutoplay(),
      onPointerUp: (_) => _scheduleResume(),
      onPointerCancel: (_) => _scheduleResume(),
      child: SizedBox(
        height: coverHeight,
        child: PageView.builder(
          controller: _controller,
          padEnds: true,
          physics: const ClampingScrollPhysics(),
          onPageChanged: (int page) {
            widget.onIndexChanged(page % widget.items.length);
            if (_autoplayTimer == null || !_autoplayTimer!.isActive) {
              _scheduleResume();
            }
          },
          itemBuilder: (BuildContext context, int index) {
            final Manga manga = widget.items[index % widget.items.length];
            return AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) {
                final double page = _controller.hasClients &&
                        _controller.position.haveDimensions
                    ? _controller.page ?? index.toDouble()
                    : index.toDouble();
                final double delta = (page - index).clamp(-1.0, 1.0);
                final double distance = delta.abs();
                final double scale =
                    1 - (distance * (1 - AppSizes.heroSideScale));
                final double opacity =
                    1 - (distance * (1 - AppSizes.heroSideOpacity));

                return Transform.scale(
                  scale: scale,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0015)
                      ..rotateY(delta * 0.1),
                    child: Opacity(opacity: opacity, child: child),
                  ),
                );
              },
              child: RepaintBoundary(
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: AppNetworkImage(
                    url: manga.coverUrl,
                    borderRadius: AppSizes.heroCardRadius,
                    memCacheWidth: memCacheWidth,
                    workKey: mangaKey(manga.sourceId, manga.id),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
