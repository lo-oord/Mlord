import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/storage/preferences_provider.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../downloads/application/downloads_providers.dart';
import '../../../downloads/data/download_notifications.dart';
import '../../../downloads/presentation/widgets/download_permissions_sheet.dart';
import '../../application/settings_providers.dart';
import '../../domain/app_settings.dart';
import 'settings_segmented.dart';
import 'settings_switch_tile.dart';
import 'settings_tile.dart';

const List<int> kNotificationIntervals = <int>[20, 60, 180];
const String _permissionHintKey = 'notifications.permissionHintShown';
const String _permissionsSheetKey = 'notifications.permissionsSheetShown';

/// Rows of the notifications section.
List<Widget> notificationSettingsTiles({
  required BuildContext context,
  required WidgetRef ref,
}) {
  final AppLocalizations l10n = context.l10n;
  final AppSettings settings = ref.watch(settingsProvider);
  final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
  final int intervalIndex = kNotificationIntervals.indexOf(
    settings.notificationIntervalMinutes,
  );

  return <Widget>[
    const _NotificationMasterSwitch(),
    SettingsSwitchTile(
      icon: PhosphorIconsRegular.bookmarks,
      title: l10n.settingsNotificationsChapters,
      value: settings.notifyNewChapters,
      enabled: settings.notificationsEnabled,
      onChanged: notifier.setNotifyNewChapters,
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.timer,
      title: l10n.settingsNotificationsInterval,
      showChevron: false,
      footer: SettingsSegmented(
        labels: <String>[
          l10n.settingsNotificationsInterval20,
          l10n.settingsNotificationsInterval60,
          l10n.settingsNotificationsInterval180,
        ],
        selectedIndex: intervalIndex < 0 ? 0 : intervalIndex,
        onChanged: (int index) =>
            notifier.setNotificationIntervalMinutes(
              kNotificationIntervals[index],
            ),
      ),
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.shieldCheck,
      title: l10n.downloadsPermissions,
      onTap: () => DownloadPermissionsSheet.show(context, force: true),
    ),
  ];
}

class _NotificationMasterSwitch extends ConsumerStatefulWidget {
  const _NotificationMasterSwitch();

  @override
  ConsumerState<_NotificationMasterSwitch> createState() =>
      _NotificationMasterSwitchState();
}

class _NotificationMasterSwitchState
    extends ConsumerState<_NotificationMasterSwitch> {
  bool _busy = false;

  Future<void> _change(bool value) async {
    if (_busy) return;
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    if (!value) {
      notifier.setNotificationsEnabled(false);
      return;
    }
    setState(() => _busy = true);
    try {
      final DownloadNotifications notifications = ref.read(
        downloadNotificationsProvider,
      );
      await notifications.init();
      await notifications.requestPermission();
      final bool granted = await notifications.canNotify();
      if (!mounted) return;
      if (!granted) {
        notifier.setNotificationsEnabled(false);
        final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
        if (!(prefs.getBool(_permissionHintKey) ?? false)) {
          await prefs.setBool(_permissionHintKey, true);
          if (mounted) {
            AppToast.warning(
              context,
              context.l10n.notificationsPermissionDeniedHint,
            );
          }
        }
        return;
      }
      final AppLocalizations l10n = context.l10n;
      await notifications.ensureChapterChannel(
        name: l10n.notifChannelName,
        description: l10n.notifChannelDescription,
      );
      notifier.setNotificationsEnabled(true);
      if (!mounted) return;
      final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
      if (!(prefs.getBool(_permissionsSheetKey) ?? false)) {
        await prefs.setBool(_permissionsSheetKey, true);
        if (mounted) {
          unawaited(DownloadPermissionsSheet.show(context, force: true));
        }
      }
    } on Object {
      notifier.setNotificationsEnabled(false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool enabled = ref.watch(
      settingsProvider.select((AppSettings settings) => settings.notificationsEnabled),
    );
    return SettingsSwitchTile(
      icon: PhosphorIconsRegular.bellRinging,
      title: l10n.settingsNotificationsEnable,
      value: enabled,
      enabled: !_busy,
      onChanged: _change,
    );
  }
}

