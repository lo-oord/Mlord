import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../account/application/account_providers.dart';
import '../../../account/domain/account_auth_state.dart';
import '../../../account/domain/account_profile.dart';
import '../../../account/presentation/widgets/account_avatar.dart';
import '../../../account/presentation/widgets/auth_widgets.dart';
import '../../../notifications/application/notifications_providers.dart';
import '../../../sync/application/sync_controller.dart';
import '../../../sync/domain/sync_models.dart';
import '../../../sync/presentation/sync_settings_section.dart';
import '../../application/stats_providers.dart';
import 'stats_card.dart';

class ProfileHeader extends ConsumerWidget {
  const ProfileHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final AccountAuthState account = ref.watch(accountProvider);
    final int unread = ref.watch(unreadNotificationsProvider);
    final bool signedIn = account.status == AccountStatus.authenticated;
    final SyncUiState sync = ref.watch(syncControllerProvider);
    final Color syncColor = !sync.enabled
        ? scheme.outline
        : sync.needsReauth
            ? scheme.error
            : sync.syncing
                ? scheme.primary
                : (sync.offline || sync.pendingCount > 0)
                    ? AppColors.gold
                    : AppColors.statusOngoing;

    return Stack(
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.topStart,
          child: IconButton(
            onPressed: () => context.push(AppRoutes.notifications),
            tooltip: l10n.settingsNotificationsTooltip,
            iconSize: 20,
            style: IconButton.styleFrom(
              backgroundColor: scheme.surface,
              side: BorderSide(color: scheme.outlineVariant),
              padding: const EdgeInsets.all(AppSizes.sm + 2),
            ),
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              backgroundColor: scheme.primary,
              textColor: scheme.onPrimary,
              child: Icon(
                PhosphorIconsRegular.bell,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        Column(
          children: <Widget>[
            const SizedBox(height: AppSizes.xxl),
            if (signedIn)
              _SignedInHeader(account: account, syncColor: syncColor)
            else
              const _GuestCard(),
            const SizedBox(height: AppSizes.xl),
            StatsCard(
              readingMinutes: ref.watch(readingMinutesProvider),
              chaptersRead: ref.watch(chaptersReadProvider),
              streakDays: ref.watch(streakDaysProvider),
            ),
          ],
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 500.ms, curve: Curves.easeOut)
        .slideY(begin: 0.05, duration: 500.ms, curve: Curves.easeOutCubic);
  }
}

class _SignedInHeader extends StatelessWidget {
  const _SignedInHeader({required this.account, required this.syncColor});

  final AccountAuthState account;
  final Color syncColor;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AccountProfile? profile = account.profile;
    final String name = profile != null && profile.displayName.isNotEmpty
        ? profile.displayName
        : account.fallbackDisplayName;
    final String initial = name.trim().isEmpty
        ? '?'
        : name.trim().substring(0, 1).toUpperCase();
    final String handle = profile?.handle ?? '';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push(AppRoutes.profile),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.sm,
            vertical: AppSizes.xs,
          ),
          child: Column(
            children: <Widget>[
              AccountAvatar(
                profile: profile,
                fallbackInitial: initial,
                size: AppSizes.profileAvatarSize,
              ),
              const SizedBox(height: AppSizes.lg),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.display.copyWith(
                        fontSize: 28,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SyncStatusDot(color: syncColor),
                ],
              ),
              if (handle.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSizes.xs),
                Text(
                  handle,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.body.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppSizes.settingsCardRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Icon(
                  PhosphorIconsRegular.user,
                  size: 21,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.accountGuestTitle,
                      style: AppTextStyles.title.copyWith(
                        fontSize: 15,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.accountGuestSubtitle,
                      style: AppTextStyles.label.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: AuthButton(
                  label: l10n.authSignIn,
                  onPressed: () => context.push(AppRoutes.login),
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: AuthButton(
                  label: l10n.authSignUp,
                  onPressed: () => context.push(AppRoutes.register),
                  variant: AuthButtonVariant.secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
