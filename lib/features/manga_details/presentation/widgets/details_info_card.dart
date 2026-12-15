import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../sources/application/sources_providers.dart';
import '../../../sources/domain/manga_source.dart';
import '../../domain/manga_details.dart';

/// Rounded card with labelled facts and thin dividers.
class DetailsInfoCard extends ConsumerWidget {
  const DetailsInfoCard({
    required this.details,
    required this.sourceId,
    super.key,
  });

  final MangaDetails details;

  /// The source that owns the work. Its row is one of the two places where
  /// the source name and logo may appear.
  final String sourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MangaSource? source = ref.watch(sourceByIdProvider(sourceId));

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
          if (rows.isEmpty && source == null) return const SizedBox.shrink();
          return Column(
            children: <Widget>[
              for (int index = 0; index < rows.length; index++) ...<Widget>[
                if (index > 0) const _InfoDivider(),
                _InfoRow(label: rows[index].$1, value: rows[index].$2),
              ],
              if (source != null) ...<Widget>[
                if (rows.isNotEmpty) const _InfoDivider(),
                _SourceRow(source: source),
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

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.source});

  final MangaSource source;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
      child: Row(
        children: <Widget>[
          Text(
            context.l10n.detailsInfoSource,
            style: AppTextStyles.label.copyWith(
              fontSize: 12.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          ClipOval(
            child: Image.asset(
              source.info.logoAsset,
              width: 20,
              height: 20,
              fit: BoxFit.cover,
              cacheWidth: 60,
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? stack) =>
                      Icon(
                        PhosphorIconsRegular.globeSimple,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Text(
            source.info.name,
            style: AppTextStyles.label.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
