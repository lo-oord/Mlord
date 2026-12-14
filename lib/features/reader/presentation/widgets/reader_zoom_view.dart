import 'package:material_ui/material_ui.dart';

/// Pinch and double tap zoom for one page.
///
/// Panning stays off at scale 1, so a vertical drag still scrolls the reader.
class ReaderZoomView extends StatefulWidget {
  const ReaderZoomView({
    required this.child,
    this.onZoomChanged,
    super.key,
  });

  final Widget child;
  final ValueChanged<bool>? onZoomChanged;

  @override
  State<ReaderZoomView> createState() => ReaderZoomViewState();
}

class ReaderZoomViewState extends State<ReaderZoomView>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformation = TransformationController();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..addListener(_onTick);

  Animation<Matrix4>? _animation;
  Offset _tapPoint = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transformation.addListener(_onTransform);
  }

  @override
  void dispose() {
    _transformation
      ..removeListener(_onTransform)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onTick() {
    final Animation<Matrix4>? animation = _animation;
    if (animation != null) _transformation.value = animation.value;
  }

  void _onTransform() {
    final bool zoomed = _transformation.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    widget.onZoomChanged?.call(zoomed);
    if (mounted) setState(() {});
  }

  void _animateTo(Matrix4 target) {
    _animation = Matrix4Tween(begin: _transformation.value, end: target).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward(from: 0);
  }

  void _toggleZoom() {
    if (_zoomed) {
      _animateTo(Matrix4.identity());
      return;
    }
    const double scale = 2.4;
    final Offset point = _tapPoint;
    _animateTo(
      Matrix4.identity()
        ..translateByDouble(point.dx, point.dy, 0, 1)
        ..scaleByDouble(scale, scale, scale, 1)
        ..translateByDouble(-point.dx, -point.dy, 0, 1),
    );
  }

  /// Drops the zoom, used when the chapter changes.
  void reset() {
    if (!_zoomed) return;
    _transformation.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (TapDownDetails details) =>
          _tapPoint = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transformation,
        minScale: 1,
        maxScale: 4,
        panEnabled: _zoomed,
        scaleEnabled: true,
        clipBehavior: Clip.hardEdge,
        child: widget.child,
      ),
    );
  }
}
