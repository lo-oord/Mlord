import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_haptics.dart';
import '../../../../core/utils/snackbars.dart';
import '../../../library/application/library_providers.dart';
import '../../application/manga_details_providers.dart';
import '../../domain/manga_details.dart';
import 'circle_icon_button.dart';

/// Main reading button plus library, download and share actions.
class DetailsActions extends ConsumerWidget {
  const DetailsActions({required this.details, required this.onRead, super.key});

  final MangaDetails details;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Set<int> read = ref.watch(readChaptersForProvider(details.id));

    final List<int> numbers = details.chapters
        .map((chapter) => chapter.number)
        .toList(growable: false);
    final int? lastRead =
        read.isEmpty ? null : read.reduce((int a, int b) => a > b ? a : b);
    final int? nextChapter = numbers.isEmpty
        ? null
        : lastRead == null
            ? numbers.reduce((int a, int b) => a < b ? a : b)
            : numbers.where((int n) => n > lastRead).fold<int?>(
                    null,
                    (int? best, int n) => best == null || n < best ? n : best,
                  ) ??
                lastRead;

    final String label = lastRead == null
        ? AppStrings.detailsStartReading
        : AppStrings.detailsContinueReading(nextChapter ?? lastRead);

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
              label: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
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
          _LibraryAction(mangaId: details.id),
          const SizedBox(width: AppSizes.sm),
          CircleIconButton(
            icon: PhosphorIconsRegular.downloadSimple,
            semanticLabel: AppStrings.detailsDownloadAll,
            size: 48,
            onPressed: () => showComingSoonSnackBar(context),
          ),
          const SizedBox(width: AppSizes.sm),
          CircleIconButton(
            icon: PhosphorIconsRegular.shareNetwork,
            semanticLabel: AppStrings.detailsShare,
            size: 48,
            onPressed: () => showComingSoonSnackBar(context),
          ),
        ],
      ),
    );
  }
}

class _LibraryAction extends ConsumerWidget {
  const _LibraryAction({required this.mangaId});

  final String mangaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool saved = ref.watch(
      libraryProvider.select((Set<String> ids) => ids.contains(mangaId)),
    );

    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? AppStrings.inLibrary : AppStrings.addToLibrary,
      child: Material(
        color: scheme.onSurface.withValues(alpha: 0.08),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.tap();
            ref.read(libraryProvider.notifier).toggle(mangaId);
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return ScaleTransition(scale: animation, child: child);
              },
              child: Icon(
                saved
                    ? PhosphorIconsFill.bookmarkSimple
                    : PhosphorIconsRegular.bookmarkSimple,
                key: ValueKey<bool>(saved),
                size: 20,
                color: saved ? scheme.primary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
