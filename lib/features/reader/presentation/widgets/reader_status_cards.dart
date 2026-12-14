import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../reader_palette.dart';

/// Small card shown where a chapter failed to load.
class ReaderChapterError extends StatelessWidget {
  const ReaderChapterError({
    required this.palette,
    required this.onRetry,
    this.notDownloaded = false,
    super.key,
  });

  final ReaderPalette palette;
  final VoidCallback onRetry;
  final bool notDownloaded;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132,
      margin: const EdgeInsets.symmetric(horizontal: AppSizes.xxl),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.foreground.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: palette.subtle.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            notDownloaded
                ? PhosphorIconsRegular.cloudSlash
                : PhosphorIconsRegular.warningCircle,
            size: 22,
            color: palette.subtle,
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            notDownloaded
                ? context.l10n.downloadsChapterNotDownloaded
                : context.l10n.readerChapterError,
            style: AppTextStyles.label.copyWith(color: palette.subtle),
          ),
          const SizedBox(height: AppSizes.xs),
          if (notDownloaded)
            Text(
              context.l10n.downloadsNoNetwork,
              style: AppTextStyles.label.copyWith(
                fontSize: 11.5,
                color: palette.subtle.withValues(alpha: 0.7),
              ),
            )
          else
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: palette.foreground,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                context.l10n.retry,
                style: AppTextStyles.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: palette.foreground,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Quiet strip that holds the place of a chapter that is still loading.
class ReaderChapterLoading extends StatelessWidget {
  const ReaderChapterLoading({required this.palette, super.key});

  final ReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: Center(
        child: AppShimmer(
          child: Container(
            height: 8,
            width: 96,
            decoration: BoxDecoration(
              color: palette.foreground.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            ),
          ),
        ),
      ),
    );
  }
}

/// Simple card after the very last page of the manga.
class ReaderEndCard extends StatelessWidget {
  const ReaderEndCard({
    required this.palette,
    required this.onBackToDetails,
    super.key,
  });

  final ReaderPalette palette;
  final VoidCallback onBackToDetails;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.xxl,
        AppSizes.xxl,
        AppSizes.xxl,
        AppSizes.huge,
      ),
      child: Column(
        children: <Widget>[
          Icon(
            PhosphorIconsRegular.flagCheckered,
            size: 26,
            color: palette.subtle,
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            context.l10n.readerEndTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(
              fontSize: 15,
              color: palette.foreground,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          TextButton(
            onPressed: onBackToDetails,
            style: TextButton.styleFrom(
              foregroundColor: palette.foreground,
              side: BorderSide(color: palette.subtle.withValues(alpha: 0.35)),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.lg,
                vertical: AppSizes.sm,
              ),
            ),
            child: Text(
              context.l10n.readerBackToDetails,
              style: AppTextStyles.label.copyWith(
                fontSize: 12.5,
                color: palette.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReaderEmptyChapter extends StatelessWidget {
  const ReaderEmptyChapter({required this.palette, super.key});

  final ReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: Center(
        child: Text(
          context.l10n.readerEmptyChapter,
          style: AppTextStyles.label.copyWith(color: palette.subtle),
        ),
      ),
    );
  }
}
