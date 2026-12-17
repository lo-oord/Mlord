import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../settings/presentation/widgets/settings_section.dart';
import '../../settings/presentation/widgets/settings_switch_tile.dart';
import '../../settings/presentation/widgets/settings_tile.dart';
import '../application/sync_controller.dart';
import '../domain/sync_models.dart';

/// Signed-in only section: sync switch, live status, manual sync and a full
/// resync action.
class SyncSettingsSection extends ConsumerWidget {
  const SyncSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final SyncUiState sync = ref.watch(syncControllerProvider);
    final SyncController controller = ref.read(syncControllerProvider.notifier);

    Future<void> toggle(bool value) async {
      if (value && sync.pendingCount > 0) {
        final bool? uploadNow = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
            return AlertDialog(
              title: Text(
                l10n.syncEnableBacklogTitle,
                style: AppTextStyles.title.copyWith(color: scheme.onSurface),
              ),
              content: Text(l10n.syncEnableBacklogMessage(sync.pendingCount)),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.syncUploadLater),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(l10n.syncUploadNow),
                ),
              ],
            );
          },
        );
        if (uploadNow == null) return;
        await controller.setSyncEnabled(true, syncNow: uploadNow);
        return;
      }
      await controller.setSyncEnabled(value);
    }

    Future<void> resync() async {
      final bool? ok = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
          return AlertDialog(
            title: Text(
              l10n.syncResyncTitle,
              style: AppTextStyles.title.copyWith(color: scheme.onSurface),
            ),
            content: Text(l10n.syncResyncMessage),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.syncResyncConfirm),
              ),
            ],
          );
        },
      );
      if (ok == true) await controller.resyncAll();
    }

    return SettingsSection(
      title: l10n.settingsSectionSync,
      children: <Widget>[
        SettingsSwitchTile(
          icon: PhosphorIconsRegular.arrowsClockwise,
          title: l10n.syncSwitchTitle,
          subtitle: l10n.syncSwitchSubtitle,
          value: sync.enabled,
          onChanged: (bool value) => toggle(value),
        ),
        SettingsTile(
          icon: PhosphorIconsRegular.cloudCheck,
          title: l10n.syncStatusTitle,
          subtitle: _statusText(l10n, sync),
          showChevron: false,
          trailing: IconButton(
            tooltip: l10n.syncNow,
            onPressed: sync.enabled && !sync.busy
                ? () => controller.syncNow()
                : null,
            icon: sync.syncing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  )
                : const Icon(PhosphorIconsRegular.arrowsClockwise, size: 19),
          ),
        ),
        SettingsTile(
          icon: PhosphorIconsRegular.arrowClockwise,
          title: l10n.syncResync,
          subtitle: l10n.syncResyncSubtitle,
          onTap: sync.enabled && !sync.busy ? resync : null,
        ),
      ],
      footer: Text(
        l10n.syncFooter,
        style: AppTextStyles.label.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  String _statusText(AppLocalizations l10n, SyncUiState sync) {
    if (!sync.enabled) return l10n.syncStatusDisabled;
    if (sync.needsReauth) return l10n.syncStatusNeedsRelogin;
    if (sync.syncing) return l10n.syncStatusSyncing;
    if (sync.offline) return l10n.syncStatusOffline;
    if (sync.pendingCount > 0) {
      return l10n.syncStatusPending(sync.pendingCount);
    }
    final DateTime? last = sync.lastSyncedAt;
    if (last == null) return l10n.syncStatusNever;
    final Duration diff = DateTime.now().toUtc().difference(last.toUtc());
    if (diff.inMinutes < 1) return l10n.syncStatusJustNow;
    if (diff.inMinutes < 60) {
      final int minutes = diff.inMinutes;
      if (minutes == 1) return l10n.syncStatusMinuteOne;
      if (minutes == 2) return l10n.syncStatusMinuteTwo;
      return l10n.syncStatusMinutes(minutes);
    }
    if (diff.inHours < 24) {
      final int hours = diff.inHours;
      if (hours == 1) return l10n.syncStatusHourOne;
      if (hours == 2) return l10n.syncStatusHourTwo;
      return l10n.syncStatusHours(hours);
    }
    final int days = diff.inDays;
    if (days == 1) return l10n.syncStatusDayOne;
    if (days == 2) return l10n.syncStatusDayTwo;
    return l10n.syncStatusDays(days);
  }
}

/// Small colored dot shown beside the account name in the settings header.
class SyncStatusDot extends StatelessWidget {
  const SyncStatusDot({required this.color, super.key});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.surface,
          width: 1.5,
        ),
      ),
    );
  }
}
