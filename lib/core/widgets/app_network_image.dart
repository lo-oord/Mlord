import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../constants/app_sizes.dart';
import 'app_shimmer.dart';

/// Cover image with a shimmer placeholder, fade-in and a quiet error state.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    required this.url,
    this.borderRadius = AppSizes.radiusMd,
    this.memCacheWidth,
    super.key,
  });

  final String url;
  final double borderRadius;
  final int? memCacheWidth;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: url.startsWith('/')
          ? Image.file(
              File(url),
              fit: BoxFit.cover,
              cacheWidth: memCacheWidth,
              errorBuilder: (
                BuildContext context,
                Object error,
                StackTrace? stack,
              ) => const _ImageError(),
            )
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              memCacheWidth: memCacheWidth,
              fadeInDuration: const Duration(milliseconds: 250),
              placeholder: (BuildContext context, String url) =>
                  const _Placeholder(),
              errorWidget: (BuildContext context, String url, Object error) =>
                  const _ImageError(),
            ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AppShimmer(
      child: ColoredBox(
        color: scheme.onSurface.withValues(alpha: 0.07),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ImageError extends StatelessWidget {
  const _ImageError();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHigh,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double side = constraints.biggest.shortestSide;
          return Center(
            child: Icon(
              PhosphorIconsRegular.imageBroken,
              size: side.isFinite ? side * 0.32 : 24,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          );
        },
      ),
    );
  }
}
