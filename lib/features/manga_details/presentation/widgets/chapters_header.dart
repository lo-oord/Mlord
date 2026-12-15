import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../downloads/domain/download_models.dart';

class ChaptersHeader extends StatelessWidget {
  const ChaptersHeader({
    required this.count,
    required this.descending,
    required this.onToggleSort,
    required this.onDownloadOptions,
    this.job,
    this.downloadEnabled = true,
    this.disabledReason,
    super.key,
  });

  final int count;
  final bool descending;
  final VoidCallback onToggleSort;

  /// Opens the floating download options. It never starts a download itself.
  final VoidCallback onDownloadOptions;

  /// Open job of this work, shown as a small progress ring in the header.
  final DownloadJob? job;

  /// False in saved mode: the header download stays in place, dimmed.
  final bool downloadEnabled;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: onToggleSort,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSizes.pageHorizontalPadding,
          end: AppSizes.sm,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: AppSizes.sectionAccentWidth,
              height: AppSizes.sectionAccentHeight,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Tooltip(
              message: context.l10n.detailsSortHint,
              child: Text(
                context.l10n.detailsChaptersCount(count),
                style: AppTextStyles.title.copyWith(
                  fontSize: 18,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: onToggleSort,
              tooltip: context.l10n.detailsSort,
              icon: AnimatedRotation(
                turns: descending ? 0 : 0.5,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: Icon(
                  PhosphorIconsRegular.arrowsDownUp,
                  size: 20,
                  color: scheme.onSurface,
                ),
              ),
            ),
            IconButton(
              onPressed: downloadEnabled ? onDownloadOptions : null,
              tooltip: downloadEnabled
                  ? context.l10n.detailsDownloadAll
                  : disabledReason ?? context.l10n.detailsDownloadAll,
              icon: Opacity(
                opacity: downloadEnabled ? 1 : 0.38,
                child: DownloadProgressIcon(
                  job: job,
                  color: scheme.onSurface,
                  activeColor: scheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Download icon that turns into a progress ring while a job is open.
class DownloadProgressIcon extends StatelessWidget {
  const DownloadProgressIcon({
    required this.job,
    required this.color,
    required this.activeColor,
    super.key,
  });

  final DownloadJob? job;
  final Color color;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final DownloadJob? value = job;
    if (value == null) {
      return Icon(PhosphorIconsRegular.downloadSimple, size: 20, color: color);
    }
    final int percent = (value.progress * 100).clamp(0, 100).round();
    return SizedBox(
      width: 26,
      height: 26,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value.progress),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOut,
            builder: (BuildContext context, double progress, Widget? child) {
              return SizedBox.expand(
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 2.2,
                  color: activeColor,
                  backgroundColor: color.withValues(alpha: 0.15),
                ),
              );
            },
          ),
          Text(
            '$percent%',
            style: AppTextStyles.label.copyWith(
              fontSize: 7.5,
              height: 1,
              color: activeColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
