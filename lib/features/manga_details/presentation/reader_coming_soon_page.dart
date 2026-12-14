import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../application/manga_details_providers.dart';
import '../domain/manga_details.dart';

/// Placeholder reader until the real one exists.
class ReaderComingSoonPage extends ConsumerWidget {
  const ReaderComingSoonPage({
    required this.mangaId,
    required this.chapterNumber,
    super.key,
  });

  final String mangaId;
  final int chapterNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MangaDetails? details = ref.watch(mangaDetailsProvider(mangaId)).value;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              AppStrings.readerComingSoon,
              style: AppTextStyles.title.copyWith(
                fontSize: 16,
                color: scheme.onSurface,
              ),
            ),
            if (details != null)
              Text(
                '${details.title} • ${AppStrings.chapterNumber(chapterNumber)}',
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.xxl),
            child: const AppStateView(
              icon: PhosphorIconsRegular.bookOpen,
              title: AppStrings.readerComingSoon,
              description: AppStrings.readerDescription,
            ),
          ),
        ),
      ),
    );
  }
}
