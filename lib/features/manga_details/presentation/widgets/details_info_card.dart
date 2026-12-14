import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/manga_details.dart';

/// Rounded card with labelled facts and thin dividers.
class DetailsInfoCard extends StatelessWidget {
  const DetailsInfoCard({required this.details, super.key});

  final MangaDetails details;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(
          alpha: scheme.brightness == Brightness.dark ? 0.45 : 0.8,
        ),
        borderRadius: BorderRadius.circular(AppSizes.infoCardRadius),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.xl,
        vertical: AppSizes.xs,
      ),
      child: Builder(
        builder: (BuildContext context) {
          final List<(String, String)> rows = <(String, String)>[
            if (details.author.trim().isNotEmpty)
              (context.l10n.detailsInfoAuthor, details.author),
            if (details.artist.trim().isNotEmpty)
              (context.l10n.detailsInfoArtist, details.artist),
            if (details.publisher.trim().isNotEmpty)
              (context.l10n.detailsInfoPublisher, details.publisher),
            if (details.releaseYear > 0)
              (context.l10n.detailsInfoYear, '${details.releaseYear}'),
          ];
          if (rows.isEmpty) return const SizedBox.shrink();
          return Column(
            children: <Widget>[
              for (int index = 0; index < rows.length; index++) ...<Widget>[
                if (index > 0) const _InfoDivider(),
                _InfoRow(label: rows[index].$1, value: rows[index].$2),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
      child: Row(
        children: <Widget>[
          Text(
            label,
            style: AppTextStyles.label.copyWith(color: scheme.onSurfaceVariant),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoDivider extends StatelessWidget {
  const _InfoDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: Theme.of(context).colorScheme.outlineVariant
          .withValues(alpha: 0.4),
    );
  }
}
