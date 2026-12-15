import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/size_format.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../downloads/application/downloads_providers.dart';
import '../../../downloads/presentation/widgets/download_permissions_sheet.dart';
import '../../application/settings_providers.dart';
import '../../domain/app_settings.dart';
import 'settings_segmented.dart';
import 'settings_switch_tile.dart';
import 'settings_tile.dart';

/// Rows of the "downloads and storage" section.
List<Widget> downloadSettingsTiles({
  required BuildContext context,
  required WidgetRef ref,
}) {
  final AppLocalizations l10n = context.l10n;
  final AppSettings settings = ref.watch(settingsProvider);
  final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
  final int used = ref.watch(downloadsTotalBytesProvider);

  const List<int> cacheLimits = <int>[250, 500, 1024];
  final int cacheIndex = cacheLimits.indexOf(settings.cacheLimitMb);

  return <Widget>[
    SettingsTile(
      icon: PhosphorIconsRegular.database,
      title: l10n.settingsCacheLimit,
      showChevron: false,
      footer: SettingsSegmented(
        labels: <String>[
          for (final int mb in cacheLimits)
            l10n.settingsCacheLimitOption(mb == 1024 ? '1GB' : '$mb MB'),
        ],
        selectedIndex: cacheIndex < 0 ? 1 : cacheIndex,
        onChanged: (int index) => notifier.setCacheLimitMb(cacheLimits[index]),
      ),
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.hardDrives,
      title: l10n.downloadsTotalSize,
      subtitle: l10n.downloadsStorageSummary(
        formatBytes(context, used),
        formatBytes(context, ref.watch(freeDiskBytesProvider).value ?? 0),
      ),
      showChevron: false,
    ),
    SettingsSwitchTile(
      icon: PhosphorIconsRegular.wifiHigh,
      title: l10n.settingsWifiOnly,
      subtitle: l10n.settingsWifiOnlyDescription,
      value: settings.wifiOnlyImages,
      onChanged: notifier.setWifiOnlyImages,
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.arrowsClockwise,
      title: l10n.downloadsConcurrent,
      showChevron: false,
      footer: SettingsSegmented(
        labels: const <String>['1', '2'],
        selectedIndex: settings.downloadConcurrentChapters - 1,
        onChanged: (int index) =>
            notifier.setDownloadConcurrentChapters(index + 1),
      ),
    ),
    SettingsSwitchTile(
      icon: PhosphorIconsRegular.bellSimple,
      title: l10n.downloadsNotifications,
      value: settings.downloadNotifications,
      onChanged: notifier.setDownloadNotifications,
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.shieldCheck,
      title: l10n.downloadsPermissions,
      onTap: () => DownloadPermissionsSheet.show(context, force: true),
    ),
    SettingsTile(
      icon: PhosphorIconsRegular.downloadSimple,
      title: l10n.settingsDownloads,
      onTap: () => context.push(AppRoutes.downloads),
    ),
    const _DeleteAllDownloadsTile(),
  ];
}

class _DeleteAllDownloadsTile extends ConsumerWidget {
  const _DeleteAllDownloadsTile();

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.downloadsDeleteAllTitle),
        content: Text(l10n.downloadsDeleteAllMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(downloadManagerProvider).deleteAllFinished();
    if (context.mounted) AppToast.success(context, l10n.downloadsDeleted);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _confirm(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.lg,
            vertical: AppSizes.md + 2,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: AppSizes.settingsIconBox,
                height: AppSizes.settingsIconBox,
                decoration: BoxDecoration(
                  color: scheme.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                ),
                child: Icon(
                  PhosphorIconsRegular.trashSimple,
                  size: 19,
                  color: scheme.error,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Text(
                  l10n.downloadsDeleteAllDownloads,
                  style: AppTextStyles.title.copyWith(
                    fontSize: 15,
                    color: scheme.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
