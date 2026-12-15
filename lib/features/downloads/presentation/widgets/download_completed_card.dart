import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/size_format.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/download_models.dart';

/// One downloaded work. Many jobs of the same work still make one card.
class DownloadCompletedCard extends StatelessWidget {
  const DownloadCompletedCard({
    required this.manga,
    required this.onTap,
    super.key,
  });

  final DownloadedManga manga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.sm),
        child: Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppSizes.settingsCardRadius),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSizes.settingsCardRadius),
            child: Container(
              padding: const EdgeInsets.all(AppSizes.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  AppSizes.settingsCardRadius,
                ),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 46,
                    height: 64,
                    child: AppNetworkImage(
                      url: manga.coverPath,
                      borderRadius: AppSizes.tileCoverRadius,
                      showLibraryBadge: false,
                      memCacheWidth: 140,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          manga.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title.copyWith(
                            fontSize: 14.5,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.downloadsBadge(
                            '${manga.chapterCount}',
                            formatBytes(context, manga.bytes),
                          ),
                          style: AppTextStyles.label.copyWith(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 16,
                    color: scheme.onSurfaceVariant,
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
