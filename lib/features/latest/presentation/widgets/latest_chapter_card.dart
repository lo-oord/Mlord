import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/domain/source_ref.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_haptics.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/relative_time.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../application/manga_meta_providers.dart';
import '../../domain/manga_meta.dart';

class LatestChapterCard extends ConsumerStatefulWidget {
  const LatestChapterCard({
    required this.manga,
    required this.onTap,
    this.onLongPress,
    this.skeleton = false,
    super.key,
  });

  final Manga manga;
  final VoidCallback onTap;
  final Future<void> Function(Rect anchor)? onLongPress;

  /// Draws a plain cover box instead of a network image for skeleton screens.
  final bool skeleton;

  @override
  ConsumerState<LatestChapterCard> createState() => _LatestChapterCardState();
}

class _LatestChapterCardState extends ConsumerState<LatestChapterCard> {
  bool _highlighted = false;

  Future<void> _handleLongPress() async {
    final Future<void> Function(Rect anchor)? handler = widget.onLongPress;
    if (handler == null) return;
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final Rect rect = box.localToGlobal(Offset.zero) & box.size;
    await AppHaptics.medium();
    if (!mounted) return;
    setState(() => _highlighted = true);
    try {
      await handler(rect);
    } finally {
      if (mounted) setState(() => _highlighted = false);
    }
  }

  Manga _merged(Manga manga, MangaMeta? meta) {
    if (meta == null) return manga;
    return manga.copyWith(
      genres: manga.genres.isEmpty ? meta.genres : null,
      status: manga.status ?? meta.status,
      rating: manga.rating == 0 ? meta.rating : null,
      releaseYear: manga.releaseYear ?? meta.releaseYear,
      chapterCount: manga.chapterCount == 0 ? meta.chapterCount : null,
      updatedAt: manga.updatedAt ?? meta.updatedAt,
      latestChapter: manga.latestChapter == 0 ? meta.latestChapter : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Manga original = widget.manga;
    final AsyncValue<MangaMeta?> asyncMeta = widget.skeleton
        ? const AsyncValue<MangaMeta?>.data(null)
        : ref.watch(mangaMetaProvider(mangaKey(original.sourceId, original.id)));
    final Manga manga = _merged(original, asyncMeta.value);
    final bool metaPending = asyncMeta.isLoading && !asyncMeta.hasValue;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int devicePixelRatio = MediaQuery.devicePixelRatioOf(context)
        .round()
        .clamp(1, 3);

    final Widget cover = widget.skeleton
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(
                AppSizes.latestCardCoverRadius,
              ),
            ),
          )
        : AppNetworkImage(
            url: manga.coverUrl,
            workKey: mangaKey(manga.sourceId, manga.id),
            borderRadius: AppSizes.latestCardCoverRadius,
            memCacheWidth: (AppSizes.latestCardCoverWidth * devicePixelRatio)
                .round(),
          );

    return AnimatedScale(
      scale: _highlighted ? 1.015 : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      child: GestureDetector(
        onLongPress: _handleLongPress,
        child: Material(
          color: scheme.surfaceContainerHigh.withValues(
            alpha: scheme.brightness == Brightness.dark
                ? (_highlighted ? 0.75 : 0.5)
                : (_highlighted ? 0.95 : 0.7),
          ),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: AppSizes.latestCardCoverWidth,
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      // The same work can appear twice on this list, so the
                      // card never uses a Hero tag that must stay unique.
                      child: cover,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          manga.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title.copyWith(
                            fontSize: 15,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSizes.xs),
                        _MetaLine(
                          pending: metaPending,
                          text: manga.genres.join(AppStrings.genresSeparator),
                          scheme: scheme,
                        ),
                        const SizedBox(height: AppSizes.sm),
                        Wrap(
                          spacing: AppSizes.sm,
                          runSpacing: AppSizes.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (manga.latestChapter > 0)
                              _Badge(
                                label: context.l10n.chapterNumber(
                                  formatChapterNumber(manga.latestChapter),
                                ),
                              ),
                            if (manga.isFresh)
                              _Badge(label: context.l10n.newBadge),
                          ],
                        ),
                        const SizedBox(height: AppSizes.sm),
                        Wrap(
                          spacing: AppSizes.sm,
                          runSpacing: AppSizes.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (manga.status != null)
                              StatusBadge(status: manga.status!),
                            if (manga.updatedAt != null)
                              _UpdatedAt(time: manga.updatedAt!)
                            else if (metaPending)
                              _PendingPill(scheme: scheme),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of genres, with a small skeleton while the facts load.
class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.pending,
    required this.text,
    required this.scheme,
  });

  final bool pending;
  final String text;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    if (text.isNotEmpty) {
      return Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.label.copyWith(
          fontSize: 12,
          color: scheme.onSurfaceVariant,
        ),
      );
    }
    if (!pending) return const SizedBox(height: 15);
    return SizedBox(
      height: 15,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppShimmer(
          child: Container(
            width: 92,
            height: 9,
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            ),
          ),
        ),
      ),
    );
  }
}

class _UpdatedAt extends StatelessWidget {
  const _UpdatedAt({required this.time});

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          PhosphorIconsRegular.clock,
          size: 12,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSizes.xs),
        Text(
          formatRelativeTime(context.l10n, time),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(
            fontSize: 11.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PendingPill extends StatelessWidget {
  const _PendingPill({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Container(
        width: 58,
        height: 18,
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: AppSizes.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Text(
        label,
        style: AppTextStyles.label.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.primary,
        ),
      ),
    );
  }
}
