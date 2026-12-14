import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../application/latest_providers.dart';
import '../domain/manga.dart';

/// Temporary details screen until the reader exists.
class MangaComingSoonPage extends ConsumerWidget {
  const MangaComingSoonPage({required this.mangaId, super.key});

  final String mangaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Manga? manga = ref.watch(mangaByIdProvider(mangaId));
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          manga?.title ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.title.copyWith(
            fontSize: 17,
            color: scheme.onSurface,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.xxl),
            child: const AppStateView(
              icon: Icons.menu_book_rounded,
              title: AppStrings.comingSoon,
              description: AppStrings.mangaDetailsSoon,
            ),
          ),
        ),
      ),
    );
  }
}
