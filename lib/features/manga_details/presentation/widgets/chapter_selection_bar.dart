import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../downloads/domain/download_models.dart';

/// Small floating action bar shown while chapters are selected.
class ChapterSelectionBar extends StatefulWidget {
  const ChapterSelectionBar({
    required this.visible,
    required this.allRead,
    required this.onToggleRead,
    required this.onMarkReadUpTo,
    required this.onDownload,
    this.onDelete,
    this.job,
    this.downloadEnabled = true,
    this.disabledReason,
    super.key,
  });

  final bool visible;

  /// True when every selected chapter is already read.
  final bool allRead;

  final VoidCallback onToggleRead;
  final VoidCallback onMarkReadUpTo;
  final VoidCallback onDownload;

  /// Extra action of the saved mode, hidden when null.
  final VoidCallback? onDelete;

  /// The open job of this work, shown as a progress ring on the action.
  final DownloadJob? job;

  /// False in saved mode: the download action is dimmed and inert.
  final bool downloadEnabled;
  final String? disabledReason;

  @override
  State<ChapterSelectionBar> createState() => _ChapterSelectionBarState();
}

class _ChapterSelectionBarState extends State<ChapterSelectionBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: widget.visible ? 1 : 0,
  );

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.4),
    end: Offset.zero,
  ).animate(_curve);

  @override
  void didUpdateWidget(covariant ChapterSelectionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    if (widget.visible) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _curve,
      builder: (BuildContext context, Widget? child) {
        final bool interactive = widget.visible && _curve.value > 0.5;
        return IgnorePointer(ignoring: !interactive, child: child);
      },
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _curve,
          child: RepaintBoundary(
            child: Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh.withValues(alpha: 0.97),
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: scheme.brightness == Brightness.dark ? 0.4 : 0.12,
                    ),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.sm,
                vertical: AppSizes.xs,
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSizes.xs,
                children: <Widget>[
                  _BarAction(
                    icon: widget.allRead
                        ? PhosphorIconsRegular.circle
                        : PhosphorIconsRegular.checkCircle,
                    label: widget.allRead
                        ? context.l10n.detailsMarkUnread
                        : context.l10n.detailsMarkRead,
                    onTap: widget.onToggleRead,
                  ),
                  _BarAction(
                    icon: PhosphorIconsRegular.arrowsDownUp,
                    label: context.l10n.detailsMarkUpTo,
                    onTap: widget.onMarkReadUpTo,
                  ),
                  _BarAction(
                    icon: PhosphorIconsRegular.downloadSimple,
                    label: context.l10n.detailsDownloadShort,
                    onTap: widget.onDownload,
                    progress: widget.job?.progress,
                    enabled: widget.downloadEnabled,
                    disabledReason: widget.disabledReason,
                  ),
                  if (widget.onDelete != null)
                    _BarAction(
                      icon: PhosphorIconsRegular.trashSimple,
                      label: context.l10n.downloadsDeleteSelected,
                      onTap: widget.onDelete!,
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

class _BarAction extends StatelessWidget {
  const _BarAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.progress,
    this.enabled = true,
    this.disabledReason,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double? progress;
  final bool enabled;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String shownLabel = enabled ? label : disabledReason ?? label;

    return Tooltip(
      message: shownLabel,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: shownLabel,
        child: Opacity(
          opacity: enabled ? 1 : 0.38,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.md,
                vertical: AppSizes.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (progress == null)
                    Icon(icon, size: 18, color: scheme.onSurface)
                  else
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          CircularProgressIndicator(
                            value: progress!.clamp(0, 1),
                            strokeWidth: 2,
                            color: scheme.primary,
                            backgroundColor: scheme.onSurface.withValues(
                              alpha: 0.12,
                            ),
                          ),
                          Text(
                            '${(progress! * 100).clamp(0, 100).round()}',
                            style: AppTextStyles.label.copyWith(
                              fontSize: 6.5,
                              height: 1,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 10.5,
                      color: scheme.onSurfaceVariant,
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
