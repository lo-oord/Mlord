import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/snackbars.dart';
import '../../../library/application/reading_providers.dart';
import '../../../library/presentation/widgets/library_action_button.dart';
import '../../domain/manga_chapter.dart';
import '../../domain/manga_details.dart';
import 'circle_icon_button.dart';

/// Main reading button plus library, download and share actions.
class DetailsActions extends ConsumerWidget {
  const DetailsActions({
    required this.details,
    required this.onRead,
    required this.onDownload,
    super.key,
  });

  final MangaDetails details;
  final VoidCallback onRead;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Set<double> read = ref.watch(readChaptersForProvider(details.id));

    final List<double> numbers = details.chapters
        .map((MangaChapter chapter) => chapter.number)
        .toList(growable: false);
    final double? lastRead = read.isEmpty
        ? null
        : read.reduce((double a, double b) => a > b ? a : b);
    final double? nextChapter = numbers.isEmpty
        ? null
        : lastRead == null
        ? numbers.reduce((double a, double b) => a < b ? a : b)
        : numbers
                  .where((double n) => n > lastRead)
                  .fold<double?>(
                    null,
                    (double? best, double n) =>
                        best == null || n < best ? n : best,
                  ) ??
              lastRead;

    final String label = lastRead == null
        ? context.l10n.detailsStartReading
        : context.l10n.detailsContinueReading(
            formatChapterNumber(nextChapter ?? lastRead),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pageHorizontalPadding,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: FilledButton.icon(
              onPressed: numbers.isEmpty ? null : onRead,
              icon: const Icon(PhosphorIconsRegular.bookOpen, size: 19),
              label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                textStyle: AppTextStyles.label.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                padding: const EdgeInsets.symmetric(vertical: AppSizes.lg),
                shape: const StadiumBorder(),
              ),
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          LibraryActionButton(
            mangaId: details.id,
            idleIcon: PhosphorIconsRegular.bookmarkSimple,
            savedIcon: PhosphorIconsFill.bookmarkSimple,
          ),
          const SizedBox(width: AppSizes.sm),
          CircleIconButton(
            icon: PhosphorIconsRegular.downloadSimple,
            semanticLabel: context.l10n.detailsDownloadAll,
            size: 48,
            onPressed: onDownload,
          ),
          const SizedBox(width: AppSizes.sm),
          CircleIconButton(
            icon: PhosphorIconsRegular.shareNetwork,
            semanticLabel: context.l10n.detailsShare,
            size: 48,
            onPressed: () => showComingSoonSnackBar(context),
          ),
        ],
      ),
    );
  }
}
