import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../sources/application/source_health_providers.dart';
import '../../../sources/application/sources_providers.dart';
import '../../application/settings_providers.dart';
import 'settings_section.dart';

/// One active source, a health dot and a switch for every source.
class SourcesSection extends ConsumerStatefulWidget {
  const SourcesSection({super.key});

  @override
  ConsumerState<SourcesSection> createState() => _SourcesSectionState();
}

class _SourcesSectionState extends ConsumerState<SourcesSection> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _check();
    });
  }

  Future<void> _check({bool force = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await ref.read(sourceHealthProvider.notifier).checkAll(force: force);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Color _color(SourceHealth health, ColorScheme scheme) => switch (health) {
    SourceHealth.working => scheme.primary,
    SourceHealth.slow => scheme.tertiary,
    SourceHealth.down => scheme.error,
    SourceHealth.unknown => scheme.onSurfaceVariant.withValues(alpha: 0.5),
  };

  String _label(AppLocalizations l10n, SourceHealth health) => switch (health) {
    SourceHealth.working => l10n.sourcesHealthWorking,
    SourceHealth.slow => l10n.sourcesHealthSlow,
    SourceHealth.down => l10n.sourcesHealthDown,
    SourceHealth.unknown => l10n.sourcesHealthUnknown,
  };

  Future<void> _activate(SourceEntry entry) async {
    if (entry.active) return;
    final SourceHealthResult? health =
        ref.read(sourceHealthProvider)[entry.info.id];
    final SourceHealth state = health?.health ?? SourceHealth.unknown;
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.sourcesSwitchTitle),
        content: Text(
          state == SourceHealth.down
              ? l10n.sourcesSwitchDown
              : state == SourceHealth.slow
              ? l10n.sourcesSwitchSlow
              : l10n.sourcesSwitchMessage,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.sourcesSwitchConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ref.read(settingsProvider.notifier).setActiveSource(entry.info.id);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<SourceEntry> entries = ref.watch(sourceEntriesProvider);
    final Map<String, SourceHealthResult> health = ref.watch(
      sourceHealthProvider,
    );
    final bool checking = _checking;

    return SettingsSection(
      title: l10n.settingsSectionSources,
      description: l10n.sourcesActiveHint,
      children: <Widget>[
        InkWell(
          onTap: checking ? null : () => _check(force: true),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.lg,
              vertical: AppSizes.md,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  PhosphorIconsRegular.arrowClockwise,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Text(
                    checking ? l10n.sourcesChecking : l10n.sourcesCheck,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 13,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                if (checking)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.primary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Divider(
          height: 1,
          color: scheme.outlineVariant.withValues(alpha: 0.4),
        ),
        for (final SourceEntry entry in entries)
          _SourceTile(
            entry: entry,
            health: health[entry.info.id],
            color: _color(
              health[entry.info.id]?.health ?? SourceHealth.unknown,
              scheme,
            ),
            label: _label(
              l10n,
              health[entry.info.id]?.health ?? SourceHealth.unknown,
            ),
            onActivate: () => _activate(entry),
          ),
      ],
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.entry,
    required this.health,
    required this.color,
    required this.label,
    required this.onActivate,
  });

  final SourceEntry entry;
  final SourceHealthResult? health;
  final Color color;
  final String label;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final int? latency = health?.latency?.inMilliseconds;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.lg,
        vertical: AppSizes.md,
      ),
      child: Row(
        children: <Widget>[
          ClipOval(
            child: Image.asset(
              entry.info.logoAsset,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              cacheWidth: 120,
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? stack) =>
                      Container(
                        width: 40,
                        height: 40,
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
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        entry.info.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(
                          fontSize: 15,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (entry.active) ...<Widget>[
                      const SizedBox(width: AppSizes.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusPill,
                          ),
                        ),
                        child: Text(
                          l10n.sourcesActiveBadge,
                          style: AppTextStyles.label.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: <Widget>[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (latency != null) ...<Widget>[
                      Text(
                        ' · ${l10n.sourcesLatency(latency)}',
                        style: AppTextStyles.label.copyWith(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: entry.active,
            activeTrackColor: scheme.primary,
            onChanged: (bool value) {
              if (value) onActivate();
            },
          ),
        ],
      ),
    );
  }
}
