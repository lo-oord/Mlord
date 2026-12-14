import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Progress row plus four reader actions. No text buttons, no repeats.
class ReaderBottomBar extends StatelessWidget {
  const ReaderBottomBar({
    required this.progress,
    required this.page,
    required this.pageCount,
    required this.onSeek,
    required this.onSeekStart,
    required this.onSeekEnd,
    required this.onPrevious,
    required this.onNext,
    required this.onChapters,
    required this.onToggleMode,
    required this.previousEnabled,
    required this.nextEnabled,
    super.key,
  });

  final ValueListenable<double> progress;
  final ValueListenable<int> page;
  final ValueListenable<int> pageCount;
  final ValueChanged<double> onSeek;
  final VoidCallback onSeekStart;
  final VoidCallback onSeekEnd;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onChapters;
  final VoidCallback onToggleMode;
  final bool previousEnabled;
  final bool nextEnabled;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppSizes.radiusLg),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSizes.md,
            AppSizes.sm,
            AppSizes.md,
            AppSizes.sm,
          ),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.9),
            border: Border(
              top: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _ProgressRow(
                  progress: progress,
                  page: page,
                  pageCount: pageCount,
                  scheme: scheme,
                  onSeek: onSeek,
                  onSeekStart: onSeekStart,
                  onSeekEnd: onSeekEnd,
                ),
                const SizedBox(height: AppSizes.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: <Widget>[
                    _ReaderAction(
                      icon: PhosphorIconsRegular.caretDoubleRight,
                      label: context.l10n.readerPreviousChapter,
                      onPressed: previousEnabled ? onPrevious : null,
                    ),
                    _ReaderAction(
                      icon: PhosphorIconsRegular.listDashes,
                      label: context.l10n.readerOpenChapters,
                      onPressed: onChapters,
                    ),
                    _ReaderAction(
                      icon: PhosphorIconsRegular.bookOpenText,
                      label: context.l10n.readerToggleMode,
                      onPressed: onToggleMode,
                    ),
                    _ReaderAction(
                      icon: PhosphorIconsRegular.caretDoubleLeft,
                      label: context.l10n.readerNextChapter,
                      onPressed: nextEnabled ? onNext : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.progress,
    required this.page,
    required this.pageCount,
    required this.scheme,
    required this.onSeek,
    required this.onSeekStart,
    required this.onSeekEnd,
  });

  final ValueListenable<double> progress;
  final ValueListenable<int> page;
  final ValueListenable<int> pageCount;
  final ColorScheme scheme;
  final ValueChanged<double> onSeek;
  final VoidCallback onSeekStart;
  final VoidCallback onSeekEnd;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (BuildContext context, double value, Widget? child) {
        return Row(
          children: <Widget>[
            Expanded(
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: 2.5,
                  activeTrackColor: scheme.primary,
                  inactiveTrackColor:
                      scheme.onSurface.withValues(alpha: 0.16),
                  thumbColor: scheme.primary,
                  overlayShape: SliderComponentShape.noOverlay,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5,
                  ),
                  trackShape: const RoundedRectSliderTrackShape(),
                ),
                child: Slider(
                  value: value.clamp(0.0, 1.0),
                  onChangeStart: (_) => onSeekStart(),
                  onChanged: onSeek,
                  onChangeEnd: (_) => onSeekEnd(),
                ),
              ),
            ),
            const SizedBox(width: AppSizes.sm),
            ValueListenableBuilder<int>(
              valueListenable: page,
              builder: (BuildContext context, int current, Widget? child) {
                return ValueListenableBuilder<int>(
                  valueListenable: pageCount,
                  builder: (BuildContext context, int total, Widget? child) {
                    final int percent = (value * 100).round();
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm + 2,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: 0.08),
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusPill),
                      ),
                      child: Text(
                        '${context.l10n.readerPageProgress(current + 1, total)}'
                        ' · ${context.l10n.readerProgressPercent(percent)}',
                        style: AppTextStyles.label.copyWith(
                          fontSize: 10.5,
                          color: scheme.onSurface,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _ReaderAction extends StatelessWidget {
  const _ReaderAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(
        icon,
        size: 21,
        color: onPressed == null
            ? scheme.onSurface.withValues(alpha: 0.28)
            : scheme.onSurface,
      ),
      style: IconButton.styleFrom(
        padding: const EdgeInsets.all(AppSizes.sm + 2),
      ),
    );
  }
}
