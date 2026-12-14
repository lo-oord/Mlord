import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../sources/application/sources_providers.dart';
import '../../application/settings_providers.dart';
import 'settings_section.dart';

/// Manga sources with their logo and an on/off switch.
class SourcesSection extends ConsumerWidget {
  const SourcesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<SourceEntry> entries = ref.watch(sourceEntriesProvider);
    final bool anyEnabled = entries.any((SourceEntry entry) => entry.enabled);

    return SettingsSection(
      title: l10n.settingsSectionSources,
      description: l10n.settingsSourcesDescription,
      footer: anyEnabled
          ? null
          : Text(
              l10n.sourcesAllOff,
              style: AppTextStyles.label.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
      children: <Widget>[
        for (final SourceEntry entry in entries) _SourceTile(entry: entry),
      ],
    );
  }
}

class _SourceTile extends ConsumerWidget {
  const _SourceTile({required this.entry});

  final SourceEntry entry;

  String _description(AppLocalizations l10n) => switch (entry.info.id) {
    'teamx' => l10n.sourceTeamXDescription,
    _ => entry.info.homepage,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.lg,
        vertical: AppSizes.md,
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            child: Image.asset(
              entry.info.logoAsset,
              width: 42,
              height: 42,
              fit: BoxFit.cover,
              cacheWidth: 126,
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? stack) =>
                      Container(
                        width: 42,
                        height: 42,
                        color: scheme.surfaceContainerHigh,
                        child: Icon(
                          PhosphorIconsRegular.globeSimple,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  entry.info.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title.copyWith(
                    fontSize: 15,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _description(l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: entry.enabled,
            activeTrackColor: scheme.primary,
            onChanged: (bool value) => ref
                .read(settingsProvider.notifier)
                .setSourceEnabled(entry.info.id, value),
          ),
        ],
      ),
    );
  }
}
