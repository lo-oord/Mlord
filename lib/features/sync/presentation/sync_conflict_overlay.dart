import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_text_styles.dart';
import '../application/sync_controller.dart';
import '../domain/sync_models.dart';

/// Floating window shown when local and cloud data must not be merged
/// silently: first login on a device with guest data, or another account on a
/// device that still has the previous user's data.
class SyncConflictOverlay extends ConsumerWidget {
  const SyncConflictOverlay({required this.conflict, super.key});

  final SyncConflict conflict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final SyncUiState sync = ref.watch(syncControllerProvider);
    final bool different = conflict.isDifferentAccount;

    Future<void> choose(SyncChoice choice) async {
      if (choice == SyncChoice.accountOnly) {
        final bool? ok = await _confirm(
          context,
          title: different
              ? l10n.syncChoiceRemoveLocal
              : l10n.syncConfirmAccountOnlyTitle,
          message: l10n.syncConfirmAccountOnlyMessage,
          confirmLabel: different
              ? l10n.syncChoiceRemoveLocal
              : l10n.syncConfirmAccountOnlyConfirm,
          destructive: true,
        );
        if (ok != true) return;
      } else if (choice == SyncChoice.deviceOnly) {
        final bool? ok = await _confirm(
          context,
          title: l10n.syncConfirmDeviceOnlyTitle,
          message: l10n.syncConfirmDeviceOnlyMessage,
          confirmLabel: l10n.syncConfirmDeviceOnlyConfirm,
          destructive: true,
        );
        if (ok != true) return;
      }
      await ref.read(syncControllerProvider.notifier).resolveConflict(choice);
    }

    final List<_ChoiceCardData> options = different
        ? <_ChoiceCardData>[
            _ChoiceCardData(
              choice: SyncChoice.merge,
              icon: PhosphorIconsRegular.gitMerge,
              title: l10n.syncChoiceMerge,
              description: l10n.syncChoiceMergeDesc,
              recommended: true,
            ),
            _ChoiceCardData(
              choice: SyncChoice.accountOnly,
              icon: PhosphorIconsRegular.cloudArrowDown,
              title: l10n.syncChoiceRemoveLocal,
              description: l10n.syncChoiceRemoveLocalDesc,
            ),
          ]
        : <_ChoiceCardData>[
            _ChoiceCardData(
              choice: SyncChoice.merge,
              icon: PhosphorIconsRegular.gitMerge,
              title: l10n.syncChoiceMerge,
              description: l10n.syncChoiceMergeDesc,
              recommended: true,
            ),
            _ChoiceCardData(
              choice: SyncChoice.accountOnly,
              icon: PhosphorIconsRegular.cloud,
              title: l10n.syncChoiceAccountOnly,
              description: l10n.syncChoiceAccountOnlyDesc,
            ),
            _ChoiceCardData(
              choice: SyncChoice.deviceOnly,
              icon: PhosphorIconsRegular.deviceMobile,
              title: l10n.syncChoiceDeviceOnly,
              description: l10n.syncChoiceDeviceOnlyDesc,
            ),
          ];

    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.45),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Material(
                color: scheme.surface,
                elevation: 12,
                borderRadius: BorderRadius.circular(AppSizes.radiusXl),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSizes.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Icon(
                        different
                            ? PhosphorIconsRegular.warning
                            : PhosphorIconsRegular.arrowsDownUp,
                        size: 30,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: AppSizes.md),
                      Text(
                        different
                            ? l10n.syncConflictDifferentTitle
                            : l10n.syncConflictTitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.title.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                      Text(
                        different
                            ? l10n.syncConflictDifferentMessage
                            : l10n.syncConflictMessage,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSizes.lg),
                      for (final _ChoiceCardData option in options) ...<Widget>[
                        _ChoiceCard(
                          data: option,
                          enabled: !sync.busy,
                          onTap: () => choose(option.choice),
                        ),
                        if (option != options.last)
                          const SizedBox(height: AppSizes.sm),
                      ],
                      if (sync.busy) ...<Widget>[
                        const SizedBox(height: AppSizes.md),
                        const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required bool destructive,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(
            title,
            style: AppTextStyles.title.copyWith(color: scheme.onSurface),
          ),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                    )
                  : null,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
  }
}

class _ChoiceCardData {
  const _ChoiceCardData({
    required this.choice,
    required this.icon,
    required this.title,
    required this.description,
    this.recommended = false,
  });

  final SyncChoice choice;
  final IconData icon;
  final String title;
  final String description;
  final bool recommended;
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.data,
    required this.enabled,
    required this.onTap,
  });

  final _ChoiceCardData data;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return Material(
      color: data.recommended
          ? scheme.primaryContainer.withValues(alpha: 0.45)
          : scheme.surfaceContainerHigh.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Icon(data.icon, size: 19, color: scheme.primary),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            data.title,
                            style: AppTextStyles.title.copyWith(
                              fontSize: 15,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        if (data.recommended) ...<Widget>[
                          const SizedBox(width: AppSizes.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              l10n.syncDefaultBadge,
                              style: AppTextStyles.label.copyWith(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.description,
                      style: AppTextStyles.label.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
