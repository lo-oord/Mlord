import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_haptics.dart';
import '../../../library/application/library_providers.dart';
import '../../domain/manga.dart';

/// Read-now button plus the library toggle.
class HeroActions extends ConsumerWidget {
  const HeroActions({required this.manga, super.key});

  final Manga manga;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        FilledButton.icon(
          onPressed: () => context.push(AppRoutes.mangaDetail(manga.id)),
          icon: const Icon(PhosphorIconsRegular.bookOpen, size: 20),
          label: const Text(AppStrings.readNow),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            textStyle: AppTextStyles.label.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.xxl,
              vertical: AppSizes.lg,
            ),
            shape: const StadiumBorder(),
          ),
        ),
        const SizedBox(width: AppSizes.md),
        _LibraryButton(mangaId: manga.id),
      ],
    );
  }
}

class _LibraryButton extends ConsumerWidget {
  const _LibraryButton({required this.mangaId});

  final String mangaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool saved =
        ref.watch(libraryProvider.select((Set<String> ids) => ids.contains(mangaId)));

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
            width: 52,
            height: 52,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return ScaleTransition(scale: animation, child: child);
              },
              child: Icon(
                saved ? PhosphorIconsRegular.check : PhosphorIconsRegular.plus,
                key: ValueKey<bool>(saved),
                size: 22,
                color: saved ? scheme.primary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
