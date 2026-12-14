import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/latest_providers.dart';
import '../../../../core/domain/manga.dart';
import 'hero_actions.dart';
import 'hero_carousel.dart';
import 'page_dots.dart';

/// Carousel plus the details of the cover in the middle.
class HeroSection extends ConsumerWidget {
  const HeroSection({required this.items, super.key});

  final List<Manga> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();

    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int index = ref.watch(heroIndexProvider).clamp(0, items.length - 1);
    final Manga current = items[index];

    return Column(
      children: <Widget>[
        HeroCarousel(
          items: items,
          currentIndex: index,
          onIndexChanged: ref.read(heroIndexProvider.notifier).select,
        ),
        const SizedBox(height: AppSizes.xxl),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: Column(
            key: ValueKey<String>(current.id),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pageHorizontalPadding,
                ),
                child: Text(
                  current.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headline.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (current.genres.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSizes.sm),
                Text(
                  current.genres.join(AppStrings.genresSeparator),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSizes.xl),
        HeroActions(manga: current),
        const SizedBox(height: AppSizes.xl),
        PageDots(count: items.length, current: index),
      ],
    );
  }
}
