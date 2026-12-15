import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/downloads_providers.dart';
import '../../data/download_permission_store.dart';

/// Floating sheet that asks for the permissions a background download needs.
///
/// It never blocks a download: refusing simply leaves the best-effort path.
class DownloadPermissionsSheet extends ConsumerStatefulWidget {
  const DownloadPermissionsSheet({super.key});

  /// Shows the sheet once in the app's life unless [force] is true.
  ///
  /// The caller must not wait for the sheet before starting the download.
  static Future<void> show(BuildContext context, {bool force = false}) async {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final DownloadPermissionStore store = container.read(
      downloadPermissionStoreProvider,
    );
    if (!force && !store.shouldShow) return;
    await store.markSeen();
    if (!context.mounted) return;
    // One real Android prompt, also when the user keeps the sheet open.
    await container.read(downloadNotificationsProvider).requestPermission();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => const DownloadPermissionsSheet(),
    );
  }

  @override
  ConsumerState<DownloadPermissionsSheet> createState() =>
      _DownloadPermissionsSheetState();
}

class _DownloadPermissionsSheetState
    extends ConsumerState<DownloadPermissionsSheet>
    with WidgetsBindingObserver {
  bool _notifications = false;
  bool _battery = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final bool notifications = await Permission.notification.isGranted;
    final bool battery = await Permission.ignoreBatteryOptimizations.isGranted;
    if (!mounted) return;
    setState(() {
      _notifications = notifications;
      _battery = battery;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(AppSizes.md),
        padding: const EdgeInsets.fromLTRB(
          AppSizes.lg,
          AppSizes.lg,
          AppSizes.lg,
          AppSizes.md,
        ),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusXl),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  PhosphorIconsRegular.shieldCheck,
                  size: 22,
                  color: scheme.primary,
                ),
                const SizedBox(width: AppSizes.sm),
                Expanded(
                  child: Text(
                    l10n.downloadsPermissionsTitle,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 17,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              l10n.downloadsPermissionsSubtitle,
              style: AppTextStyles.label.copyWith(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            _PermissionRow(
              icon: PhosphorIconsRegular.bellRinging,
              title: l10n.downloadsPermissionNotifications,
              body: l10n.downloadsPermissionNotificationsBody,
              granted: _notifications,
              onAllow: () async {
                await ref
                    .read(downloadNotificationsProvider)
                    .requestPermission();
                await _refresh();
              },
            ),
            const SizedBox(height: AppSizes.md),
            _PermissionRow(
              icon: PhosphorIconsRegular.batteryCharging,
              title: l10n.downloadsPermissionBattery,
              body: l10n.downloadsPermissionBatteryBody,
              granted: _battery,
              onAllow: () async {
                await Permission.ignoreBatteryOptimizations.request();
                await _refresh();
              },
            ),
            const SizedBox(height: AppSizes.md),
            _PermissionRow(
              icon: PhosphorIconsRegular.arrowsClockwise,
              title: l10n.downloadsPermissionBackground,
              body: l10n.downloadsPermissionBackgroundBody,
              granted: null,
              onAllow: openAppSettings,
            ),
            const SizedBox(height: AppSizes.md),
            Container(
              padding: const EdgeInsets.all(AppSizes.md),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    PhosphorIconsRegular.info,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Text(
                      l10n.downloadsPermissionOemNote,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.md),
            Text(
              _notifications
                  ? l10n.downloadsPermissionNote
                  : l10n.downloadsPermissionAlertHint,
              style: AppTextStyles.label.copyWith(
                fontSize: 11.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSizes.sm),
            Row(
              children: <Widget>[
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(downloadPermissionStoreProvider)
                        .setNever(true);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  child: Text(l10n.downloadsPermissionNever),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.primary,
                  ),
                  child: Text(l10n.downloadsPermissionLater),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.granted,
    required this.onAllow,
  });

  final IconData icon;
  final String title;
  final String body;

  /// null for the manual background step, which has no API status.
  final bool? granted;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final bool isGranted = granted == true;

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 19, color: scheme.onSurfaceVariant),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        title,
                        style: AppTextStyles.title.copyWith(
                          fontSize: 13.5,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (granted != null) ...<Widget>[
                      const SizedBox(width: AppSizes.xs),
                      Icon(
                        isGranted
                            ? PhosphorIconsRegular.checkCircle
                            : PhosphorIconsRegular.circle,
                        size: 13,
                        color: isGranted
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        isGranted
                            ? l10n.downloadsPermissionGranted
                            : l10n.downloadsPermissionDenied,
                        style: AppTextStyles.label.copyWith(
                          fontSize: 10,
                          color: isGranted
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: AppTextStyles.label.copyWith(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.xs),
          TextButton(
            onPressed: onAllow,
            style: TextButton.styleFrom(
              foregroundColor: scheme.primary,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              l10n.downloadsPermissionAllow,
              style: AppTextStyles.label.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
