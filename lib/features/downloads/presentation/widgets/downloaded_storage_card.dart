import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/size_format.dart';
import '../../application/downloads_providers.dart';
import '../../domain/download_models.dart';

/// Size of one saved work, with the delete-all action of the saved mode.
class DownloadedStorageCard extends ConsumerWidget {
  const DownloadedStorageCard({
    required this.mangaId,
    required this.onDeleteAll,
    super.key,
  });

  final String mangaId;
  final VoidCallback onDeleteAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final List<DownloadedManga> saved = ref.watch(downloadedMangasProvider);
    DownloadedManga? mine;
    for (final DownloadedManga manga in saved) {
      if (manga.mangaId == mangaId) {
        mine = manga;
        break;
      }
    }
    final int bytes = mine?.bytes ?? 0;
    final int count = mine?.chapterCount ?? 0;

    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppSizes.settingsCardRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Icon(
              PhosphorIconsRegular.hardDrives,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.downloadsStorageTitle,
                  style: AppTextStyles.title.copyWith(
                    fontSize: 14,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.downloadsBadge('$count', formatBytes(context, bytes)),
                  style: AppTextStyles.label.copyWith(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onDeleteAll,
            style: TextButton.styleFrom(foregroundColor: scheme.error),
            child: Text(l10n.downloadsDeleteAll),
          ),
        ],
      ),
    );
  }
}
