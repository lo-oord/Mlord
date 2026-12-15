import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../library/presentation/widgets/library_action_button.dart';

/// Compact header with the manga name, the chapter and two actions.
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    required this.mangaId,
    required this.sourceId,
    required this.title,
    required this.coverUrl,
    required this.chapter,
    required this.onBack,
    required this.onSettings,
    super.key,
  });

  final String mangaId;
  final String sourceId;
  final String title;
  final String coverUrl;
  final double chapter;
  final VoidCallback onBack;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppSizes.radiusLg),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSizes.xs,
            AppSizes.xs,
            AppSizes.sm,
            AppSizes.xs,
          ),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.86),
            border: Border(
              bottom: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: onBack,
                tooltip: context.l10n.detailsBack,
                icon: Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? PhosphorIconsRegular.arrowRight
                      : PhosphorIconsRegular.arrowLeft,
                  size: 21,
                  color: scheme.onSurface,
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.xs + 2),
                child: SizedBox(
                  width: 28,
                  height: 40,
                  child: AppNetworkImage(
                    url: coverUrl,
                    borderRadius: AppSizes.xs + 2,
                    showLibraryBadge: false,
                    memCacheWidth: 120,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(
                        fontSize: 14.5,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      context.l10n.chapterNumber(formatChapterNumber(chapter)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              LibraryActionButton(
                mangaId: mangaId,
                sourceId: sourceId,
                idleIcon: PhosphorIconsRegular.bookmarkSimple,
                savedIcon: PhosphorIconsFill.bookmarkSimple,
                size: 40,
              ),
              IconButton(
                onPressed: onSettings,
                tooltip: context.l10n.readerSettingsTitle,
                icon: Icon(
                  PhosphorIconsRegular.sliders,
                  size: 20,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
