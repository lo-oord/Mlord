import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/domain/source_ref.dart';
import '../../../../core/utils/share_actions.dart';
import '../../../downloads/domain/download_models.dart';
import '../../../library/application/reading_providers.dart';
import '../../../library/presentation/widgets/library_action_button.dart';
import '../../domain/manga_chapter.dart';
import '../../domain/manga_details.dart';
import 'chapters_header.dart';
import 'circle_icon_button.dart';

/// Main reading button plus library, download and share actions.
class DetailsActions extends ConsumerStatefulWidget {
  const DetailsActions({
    required this.details,
    required this.sourceId,
    required this.onRead,
    required this.onDownload,
    this.job,
    this.downloadEnabled = true,
    this.disabledReason,
    super.key,
  });

  final MangaDetails details;
  final String sourceId;
  final VoidCallback onRead;

  /// Opens the download options anchored to the download button.
  final ValueChanged<Rect> onDownload;

  /// Open job of this work, shown as a progress ring on the button.
  final DownloadJob? job;

  /// False in saved mode: the button stays in place, dimmed and disabled.
  final bool downloadEnabled;
  final String? disabledReason;

  @override
  ConsumerState<DetailsActions> createState() => _DetailsActionsState();
}

class _DetailsActionsState extends ConsumerState<DetailsActions> {
  final GlobalKey _downloadKey = GlobalKey();

  void _openDownloadOptions() {
    final RenderBox? box =
        _downloadKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    widget.onDownload(box.localToGlobal(Offset.zero) & box.size);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MangaDetails details = widget.details;
    final String sourceId = widget.sourceId;
    final Set<double> read = ref.watch(
      readChaptersForProvider(mangaKey(sourceId, details.id)),
    );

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
              onPressed: numbers.isEmpty ? null : widget.onRead,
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
            snapshot: Manga(
              id: details.id,
              sourceId: sourceId,
              title: details.title,
              coverUrl: details.coverUrl,
              genres: details.genres,
              latestChapter: details.chapters.isEmpty
                  ? 0
                  : details.chapters.last.number,
              updatedAt: null,
              isNew: false,
              description: details.description,
              releaseYear: details.releaseYear > 0 ? details.releaseYear : null,
              rating: details.rating,
              status: details.status,
            ),
            sourceId: sourceId,
            mangaId: details.id,
            idleIcon: PhosphorIconsRegular.bookmarkSimple,
            savedIcon: PhosphorIconsFill.bookmarkSimple,
          ),
          const SizedBox(width: AppSizes.sm),
          Tooltip(
            message: widget.downloadEnabled
                ? context.l10n.detailsDownloadAll
                : widget.disabledReason ?? context.l10n.detailsDownloadAll,
            child: Semantics(
              button: true,
              enabled: widget.downloadEnabled,
              label: widget.downloadEnabled
                  ? context.l10n.detailsDownloadAll
                  : widget.disabledReason ?? context.l10n.detailsDownloadAll,
              child: Opacity(
                opacity: widget.downloadEnabled ? 1 : 0.38,
                child: SizedBox(
                  key: _downloadKey,
                  width: 48,
                  height: 48,
                  child: Material(
                    color: scheme.onSurface.withValues(alpha: 0.08),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: widget.downloadEnabled
                          ? _openDownloadOptions
                          : null,
                      child: Center(
                        child: DownloadProgressIcon(
                          job: widget.job,
                          color: scheme.onSurface,
                          activeColor: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          CircleIconButton(
            icon: PhosphorIconsRegular.shareNetwork,
            semanticLabel: context.l10n.detailsShare,
            size: 48,
            onPressed: () => shareWork(context, title: details.title),
          ),
        ],
      ),
    );
  }
}
