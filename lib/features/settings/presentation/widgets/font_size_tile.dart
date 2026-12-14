import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/settings_providers.dart';
import '../../domain/app_settings.dart';
import 'settings_tile.dart';

class FontSizeTile extends ConsumerWidget {
  const FontSizeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    final List<String> labels = <String>[
      l10n.settingsFontSmall,
      l10n.settingsFontMedium,
      l10n.settingsFontLarge,
      l10n.settingsFontXLarge,
    ];
    final int index = AppFontSize.values.indexOf(settings.fontSize);

    void select(double value) =>
        notifier.setFontSize(AppFontSize.values[value.round()]);

    return SettingsTile(
      icon: PhosphorIconsRegular.textAa,
      title: l10n.settingsFontSize,
      showChevron: false,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSizes.md),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Text(
              l10n.settingsFontPreview,
              style: AppTextStyles.body.copyWith(color: scheme.onSurface),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: scheme.primary,
              inactiveTrackColor: scheme.surfaceContainerHigh,
              thumbColor: scheme.primary,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: index.toDouble(),
              min: 0,
              max: (AppFontSize.values.length - 1).toDouble(),
              divisions: AppFontSize.values.length - 1,
              label: labels[index],
              onChanged: select,
            ),
          ),
          Row(
            children: <Widget>[
              for (int i = 0; i < labels.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => select(i.toDouble()),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 11,
                        fontWeight:
                            i == index ? FontWeight.w700 : FontWeight.w500,
                        color: i == index
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
