import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../settings/application/settings_providers.dart';
import '../../../settings/domain/app_settings.dart';
import '../../../settings/presentation/widgets/settings_segmented.dart';
import '../../../settings/presentation/widgets/settings_switch_tile.dart';
import '../../../settings/presentation/widgets/settings_tile.dart';

/// The reader settings rows, shared by the settings page and the reader sheet.
List<Widget> readerSettingsTiles({
  required BuildContext context,
  required WidgetRef ref,
}) {
  final AppLocalizations l10n = context.l10n;
  final AppSettings settings = ref.watch(settingsProvider);
  final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
  final bool paged = settings.readerMode == ReaderMode.paged;

  return <Widget>[
    SettingsTile(
      icon: PhosphorIconsRegular.bookOpenText,
      title: l10n.readerMode,
      showChevron: false,
      footer: SettingsSegmented(
        labels: <String>[l10n.readerModeContinuous, l10n.readerModePaged],
        selectedIndex: ReaderMode.values.indexOf(settings.readerMode),
        onChanged: (int index) =>
            notifier.setReaderMode(ReaderMode.values[index]),
      ),
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.arrowsLeftRight,
      title: l10n.readerDirection,
      showChevron: false,
      footer: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: paged ? 1 : 0.45,
        child: IgnorePointer(
          ignoring: !paged,
          child: SettingsSegmented(
            labels: <String>[
              l10n.readerDirectionRtl,
              l10n.readerDirectionLtr,
              l10n.readerDirectionVertical,
            ],
            selectedIndex: ReaderPageDirection.values.indexOf(
              settings.readerDirection,
            ),
            onChanged: (int index) =>
                notifier.setReaderDirection(ReaderPageDirection.values[index]),
          ),
        ),
      ),
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.crop,
      title: l10n.readerImageFit,
      showChevron: false,
      footer: SettingsSegmented(
        labels: <String>[
          l10n.readerFitWidth,
          l10n.readerFitHeight,
          l10n.readerFitOriginal,
        ],
        selectedIndex: ReaderImageFit.values.indexOf(settings.readerFit),
        onChanged: (int index) =>
            notifier.setReaderFit(ReaderImageFit.values[index]),
      ),
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.circleHalf,
      title: l10n.readerBackground,
      showChevron: false,
      footer: SettingsSegmented(
        labels: <String>[
          l10n.readerBackgroundBlack,
          l10n.readerBackgroundDark,
          l10n.readerBackgroundWhite,
        ],
        selectedIndex: ReaderBackground.values.indexOf(
          settings.readerBackground,
        ),
        onChanged: (int index) =>
            notifier.setReaderBackground(ReaderBackground.values[index]),
      ),
    ),
    SettingsSwitchTile(
      icon: PhosphorIconsRegular.sunDim,
      title: l10n.readerKeepAwake,
      value: settings.readerKeepAwake,
      onChanged: notifier.setReaderKeepAwake,
    ),
    SettingsSwitchTile(
      icon: PhosphorIconsRegular.speakerHigh,
      title: l10n.readerVolumeKeys,
      value: settings.readerVolumeKeys,
      onChanged: notifier.setReaderVolumeKeys,
    ),
    SettingsSwitchTile(
      icon: PhosphorIconsRegular.listDashes,
      title: l10n.readerShowDivider,
      value: settings.readerShowDivider,
      onChanged: notifier.setReaderShowDivider,
    ),
    SettingsSwitchTile(
      icon: PhosphorIconsRegular.eyeSlash,
      title: l10n.readerAutoHide,
      value: settings.readerAutoHide,
      onChanged: notifier.setReaderAutoHide,
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.timer,
      title: l10n.readerHideDelay,
      showChevron: false,
      footer: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: settings.readerAutoHide ? 1 : 0.45,
        child: IgnorePointer(
          ignoring: !settings.readerAutoHide,
          child: SettingsSegmented(
            labels: <String>[
              l10n.readerHideDelayShort,
              l10n.readerHideDelayNormal,
              l10n.readerHideDelayLong,
            ],
            selectedIndex: ReaderHideDelay.values.indexOf(
              settings.readerHideDelay,
            ),
            onChanged: (int index) =>
                notifier.setReaderHideDelay(ReaderHideDelay.values[index]),
          ),
        ),
      ),
    ),
  ];
}
