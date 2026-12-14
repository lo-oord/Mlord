import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/snackbars.dart';
import '../../domain/manga_source.dart';
import 'settings_badge.dart';
import 'settings_section.dart';

/// Source rows when they exist, otherwise a calm empty card. No fake data.
class SourcesSection extends StatelessWidget {
  const SourcesSection({this.sources = const <MangaSource>[], super.key});

  final List<MangaSource> sources;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return SettingsSection(
      title: l10n.settingsSectionSources,
      description: l10n.settingsSourcesDescription,
      children: sources.isEmpty
          ? <Widget>[_SourcesEmpty()]
          : <Widget>[
              for (final MangaSource source in sources)
                _SourceTile(source: source),
            ],
    );
  }
}

class _SourcesEmpty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.lg,
        vertical: AppSizes.xl,
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.surfaceContainerHigh,
            ),
            child: Icon(
              PhosphorIconsRegular.globeSimple,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            l10n.settingsSourcesEmptyTitle,
            style: AppTextStyles.title.copyWith(
              fontSize: 15,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSizes.xs),
          Text(
            l10n.settingsSourcesEmptyDescription,
            textAlign: TextAlign.center,
            style: AppTextStyles.label.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          SettingsBadge(text: l10n.comingSoon),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.source});

  final MangaSource source;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.lg,
        vertical: AppSizes.md,
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: scheme.surfaceContainerHigh,
            child: Text(
              source.name.isEmpty ? '?' : source.name.substring(0, 1),
              style: AppTextStyles.title.copyWith(color: scheme.onSurface),
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Text(
              source.name,
              style: AppTextStyles.title.copyWith(
                fontSize: 15,
                color: scheme.onSurface,
              ),
            ),
          ),
          Switch.adaptive(
            value: source.enabled,
            activeTrackColor: scheme.primary,
            onChanged: (bool value) => showComingSoonSnackBar(context),
          ),
        ],
      ),
    );
  }
}
