import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/format.dart';
import '../../../library/application/reading_providers.dart';
import 'reader_settings_tiles.dart';

const double _handleWidth = 40;

Widget _sheetFrame({
  required BuildContext context,
  required String title,
  required Widget child,
  double? heightFactor,
}) {
  final ColorScheme scheme = Theme.of(context).colorScheme;

  final Widget body = Column(
    mainAxisSize: heightFactor == null ? MainAxisSize.min : MainAxisSize.max,
    children: <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: AppSizes.sm),
        child: Container(
          width: _handleWidth,
          height: 4,
          decoration: BoxDecoration(
            color: scheme.onSurface.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.xl,
          AppSizes.md,
          AppSizes.xl,
          AppSizes.sm,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.title.copyWith(
                  fontSize: 16,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
      child,
    ],
  );

  return Container(
    decoration: BoxDecoration(
      color: scheme.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppSizes.radiusXl),
      ),
    ),
    child: heightFactor == null
        ? body
        : FractionallySizedBox(heightFactor: heightFactor, child: body),
  );
}

/// Chapter list with the current chapter marked and the read ones dimmed.
Future<void> showReaderChaptersSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String mangaId,
  required List<double> chapters,
  required double current,
  required ValueChanged<double> onSelected,
}) {
  final Set<double> read = ref.read(readChaptersForProvider(mangaId));
  final List<double> ordered = chapters.reversed.toList(growable: false);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (BuildContext sheetContext) {
      final ColorScheme scheme = Theme.of(sheetContext).colorScheme;
      return _sheetFrame(
        context: sheetContext,
        title: context.l10n.readerChaptersTitle,
        heightFactor: 0.72,
        child: Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.sm,
              AppSizes.xs,
              AppSizes.sm,
              AppSizes.xxl,
            ),
            itemCount: ordered.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(height: 2),
            itemBuilder: (BuildContext context, int index) {
              final double number = ordered[index];
              final bool isCurrent = number == current;
              final bool isRead = read.contains(number);

              return Material(
                color: isCurrent
                    ? scheme.primary.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    if (!isCurrent) onSelected(number);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.md,
                      vertical: AppSizes.md,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          isCurrent
                              ? PhosphorIconsRegular.bookOpenText
                              : isRead
                              ? PhosphorIconsRegular.checkCircle
                              : PhosphorIconsRegular.circle,
                          size: 17,
                          color: isCurrent
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSizes.md),
                        Expanded(
                          child: Text(
                            context.l10n.chapterNumber(
                              formatChapterNumber(number),
                            ),
                            style: AppTextStyles.label.copyWith(
                              fontSize: 13.5,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isCurrent || !isRead
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    },
  );
}

/// Reader preferences, the same rows as the reader section in settings.
Future<void> showReaderSettingsSheet({
  required BuildContext context,
  required WidgetRef ref,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (BuildContext sheetContext) {
      return Consumer(
        builder: (BuildContext context, WidgetRef sheetRef, Widget? _) {
          return _sheetFrame(
            context: context,
            title: context.l10n.readerSettingsTitle,
            child: Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSizes.lg,
                  AppSizes.xs,
                  AppSizes.lg,
                  AppSizes.xxl,
                ),
                child: Column(
                  children: <Widget>[
                    for (final Widget tile in readerSettingsTiles(
                      context: context,
                      ref: sheetRef,
                    ))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.sm),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHigh
                                .withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusMd,
                            ),
                          ),
                          child: tile,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
