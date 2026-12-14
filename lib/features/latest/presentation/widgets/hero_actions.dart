import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../library/presentation/widgets/library_action_button.dart';
import '../../../../core/domain/manga.dart';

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
        LibraryActionButton(
          mangaId: manga.id,
          idleIcon: PhosphorIconsRegular.plus,
          savedIcon: PhosphorIconsRegular.check,
          size: 52,
        ),
      ],
    );
  }
}
