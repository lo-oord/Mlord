import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';

const List<String> favoriteGenreKeys = <String>[
  'Action',
  'Adventure',
  'Comedy',
  'Drama',
  'Fantasy',
  'Horror',
  'Mystery',
  'Romance',
  'Sci-Fi',
  'Slice of Life',
  'Sports',
  'Thriller',
];

String favoriteGenreLabel(AppLocalizations l10n, String key) {
  return switch (key) {
    'Action' => l10n.genreAction,
    'Adventure' => l10n.genreAdventure,
    'Comedy' => l10n.genreComedy,
    'Drama' => l10n.genreDrama,
    'Fantasy' => l10n.genreFantasy,
    'Horror' => l10n.genreHorror,
    'Mystery' => l10n.genreMystery,
    'Romance' => l10n.genreRomance,
    'Sci-Fi' => l10n.genreSciFi,
    'Slice of Life' => l10n.genreSliceOfLife,
    'Sports' => l10n.genreSports,
    'Thriller' => l10n.genreThriller,
    _ => key,
  };
}

/// Multi-select chips for the favorite genres of the profile.
class GenreSelector extends StatelessWidget {
  const GenreSelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return Wrap(
      spacing: AppSizes.sm,
      runSpacing: AppSizes.sm,
      children: <Widget>[
        for (final String genre in favoriteGenreKeys)
          FilterChip(
            label: Text(favoriteGenreLabel(l10n, genre)),
            selected: selected.contains(genre),
            showCheckmark: false,
            labelStyle: AppTextStyles.label.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected.contains(genre)
                  ? scheme.primary
                  : scheme.onSurfaceVariant,
            ),
            backgroundColor: scheme.surfaceContainerHigh,
            selectedColor: scheme.primary.withValues(alpha: 0.14),
            side: BorderSide(
              color: selected.contains(genre)
                  ? scheme.primary
                  : scheme.outlineVariant,
            ),
            shape: const StadiumBorder(),
            onSelected: (bool value) {
              final Set<String> next = <String>{...selected};
              if (value) {
                next.add(genre);
              } else {
                next.remove(genre);
              }
              onChanged(next);
            },
          ),
      ],
    );
  }
}
