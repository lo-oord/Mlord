import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/router/app_routes.dart';
import '../../../notifications/application/notifications_providers.dart';
import '../../application/stats_providers.dart';
import '../../domain/user_profile.dart';
import 'stats_card.dart';

class ProfileHeader extends ConsumerWidget {
  const ProfileHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final UserProfile profile = ref.watch(userProfileProvider);
    final int unread = ref.watch(unreadNotificationsProvider);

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
            _Avatar(profile: profile),
            const SizedBox(height: AppSizes.lg),
            Text(
              profile.username,
              style: AppTextStyles.body.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              profile.displayName,
              style: AppTextStyles.display.copyWith(
                fontSize: 28,
                color: scheme.onSurface,
              ),
            ),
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String? asset = profile.avatarAsset;

    return Container(
      width: AppSizes.profileAvatarSize,
      height: AppSizes.profileAvatarSize,
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.brandSoft, AppColors.brandDeep],
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surfaceContainerHigh,
          border: Border.all(color: scheme.surface, width: 3),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: asset == null
            ? Text(
                profile.initial,
                style: AppTextStyles.display.copyWith(
                  fontSize: 40,
                  color: scheme.onSurface,
                ),
              )
            : Image.asset(asset, fit: BoxFit.cover),
      ),
    );
  }
}
