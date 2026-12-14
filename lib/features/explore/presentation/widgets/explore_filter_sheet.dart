import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/domain/manga_filter.dart';
import '../../../../core/domain/manga_status.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../application/explore_providers.dart';

Future<MangaFilter?> showExploreFilterSheet({
  required BuildContext context,
  required MangaFilter current,
}) {
  return showModalBottomSheet<MangaFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) => _ExploreFilterSheet(initial: current),
  );
}

class _ExploreFilterSheet extends ConsumerStatefulWidget {
  const _ExploreFilterSheet({required this.initial});

  final MangaFilter initial;

  @override
  ConsumerState<_ExploreFilterSheet> createState() =>
      _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends ConsumerState<_ExploreFilterSheet> {
  late Set<String> _genres = <String>{...widget.initial.genres};
  late MangaStatus? _status = widget.initial.status;
  late int? _year = widget.initial.year;
  late MangaSort _sort = widget.initial.sort;

  void _reset() {
    setState(() {
      _genres = <String>{};
      _status = null;
      _year = null;
      _sort = MangaSort.newest;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AsyncValue<MangaFacets> facets = ref.watch(exploreFacetsProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXXl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: AppSizes.md),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pageHorizontalPadding,
                AppSizes.lg,
                AppSizes.pageHorizontalPadding,
                AppSizes.sm,
              ),
              child: Row(
                children: <Widget>[
                  Text(
                    AppStrings.filterTitle,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 19,
                      color: scheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _reset,
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant,
                      textStyle: AppTextStyles.label,
                    ),
                    child: const Text(AppStrings.filterReset),
                  ),
                ],
              ),
            ),
            Flexible(
              child: facets.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSizes.xxl),
                  child: AppShimmer(
                    child: ShimmerBlock(
                      width: double.infinity,
                      height: 180,
                      radius: AppSizes.radiusLg,
                    ),
                  ),
                ),
                error: (Object error, StackTrace stack) => const SizedBox(
                  height: 120,
                  child: Center(child: Text(AppStrings.latestErrorDescription)),
                ),
                data: (MangaFacets facets) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.pageHorizontalPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _SectionLabel(text: AppStrings.filterGenres),
                      Wrap(
                        spacing: AppSizes.sm,
                        runSpacing: AppSizes.sm,
                        children: <Widget>[
                          for (final String genre in facets.genres)
                            _ChoiceChip(
                              label: genre,
                              selected: _genres.contains(genre),
                              onTap: () => setState(() {
                                if (!_genres.remove(genre)) _genres.add(genre);
                              }),
                            ),
                        ],
                      ),
                      _SectionLabel(text: AppStrings.filterStatus),
                      Wrap(
                        spacing: AppSizes.sm,
                        runSpacing: AppSizes.sm,
                        children: <Widget>[
                          for (final MangaStatus status in MangaStatus.values)
                            _ChoiceChip(
                              label: statusLabelAndColor(status).$1,
                              selected: _status == status,
                              onTap: () => setState(
                                () => _status = _status == status ? null : status,
                              ),
                            ),
                        ],
                      ),
                      _SectionLabel(text: AppStrings.filterYear),
                      Wrap(
                        spacing: AppSizes.sm,
                        runSpacing: AppSizes.sm,
                        children: <Widget>[
                          for (final int year in facets.years)
                            _ChoiceChip(
                              label: '$year',
                              selected: _year == year,
                              onTap: () => setState(
                                () => _year = _year == year ? null : year,
                              ),
                            ),
                        ],
                      ),
                      _SectionLabel(text: AppStrings.filterSort),
                      Wrap(
                        spacing: AppSizes.sm,
                        runSpacing: AppSizes.sm,
                        children: <Widget>[
                          _ChoiceChip(
                            label: AppStrings.sortRating,
                            selected: _sort == MangaSort.rating,
                            onTap: () =>
                                setState(() => _sort = MangaSort.rating),
                          ),
                          _ChoiceChip(
                            label: AppStrings.sortNewest,
                            selected: _sort == MangaSort.newest,
                            onTap: () =>
                                setState(() => _sort = MangaSort.newest),
                          ),
                          _ChoiceChip(
                            label: AppStrings.sortTitle,
                            selected: _sort == MangaSort.title,
                            onTap: () =>
                                setState(() => _sort = MangaSort.title),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.xl),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(
                            MangaFilter(
                              genres: _genres,
                              status: _status,
                              year: _year,
                              sort: _sort,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSizes.lg,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(AppStrings.filterApply),
                        ),
                      ),
                      const SizedBox(height: AppSizes.lg),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSizes.lg,
        bottom: AppSizes.md,
      ),
      child: Text(
        text,
        style: AppTextStyles.label.copyWith(
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.lg,
          vertical: AppSizes.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.16)
              : scheme.onSurface.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          border: Border.all(
            color: selected
                ? scheme.primary.withValues(alpha: 0.5)
                : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.label.copyWith(
            color: selected ? scheme.primary : scheme.onSurface,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
