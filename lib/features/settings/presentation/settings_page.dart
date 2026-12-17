import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../account/application/account_providers.dart';
import '../../account/domain/account_auth_state.dart';
import '../../reader/presentation/widgets/reader_settings_tiles.dart';
import '../../sync/presentation/sync_settings_section.dart';
import '../application/cache_providers.dart';
import '../application/settings_providers.dart';
import '../domain/app_settings.dart';
import 'widgets/cache_tile.dart';
import 'widgets/download_settings_tiles.dart';
import 'widgets/font_size_tile.dart';
import 'widgets/language_tile.dart';
import 'widgets/notification_settings_tiles.dart';
import 'widgets/profile_header.dart';
import 'widgets/settings_badge.dart';
import 'widgets/settings_section.dart';
import 'widgets/settings_segmented.dart';
import 'widgets/settings_switch_tile.dart';
import 'widgets/settings_tile.dart';
import 'widgets/sources_section.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    final bool signedIn =
        ref.watch(accountProvider).status == AccountStatus.authenticated;

    final bool systemDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final bool darkActive = switch (settings.theme) {
      AppThemeChoice.dark => true,
      AppThemeChoice.light => false,
      AppThemeChoice.system => systemDark,
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pageHorizontalPadding,
                AppSizes.sm,
                AppSizes.pageHorizontalPadding,
                AppSizes.settingsBottomInset,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate(<Widget>[
                  const ProfileHeader(),
                  const SizedBox(height: AppSizes.xl),
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: AppSizes.xl),

                  // 1. Appearance and display.
                  _reveal(
                    SettingsSection(
                      title: l10n.settingsSectionAppearance,
                      children: <Widget>[
                        const LanguageTile(),
                        SettingsTile(
                          icon: PhosphorIconsRegular.palette,
                          title: l10n.settingsTheme,
                          showChevron: false,
                          footer: SettingsSegmented(
                            labels: <String>[
                              l10n.settingsThemeDark,
                              l10n.settingsThemeLight,
                              l10n.settingsThemeSystem,
                            ],
                            selectedIndex: AppThemeChoice.values.indexOf(
                              settings.theme,
                            ),
                            onChanged: (int index) =>
                                notifier.setTheme(AppThemeChoice.values[index]),
                          ),
                        ),
                        SettingsSwitchTile(
                          icon: PhosphorIconsRegular.circleHalf,
                          title: l10n.settingsAmoled,
                          subtitle: l10n.settingsAmoledDescription,
                          badge: SettingsBadge(text: l10n.settingsAmoledBadge),
                          value: settings.amoled,
                          enabled: darkActive,
                          onChanged: notifier.setAmoled,
                        ),
                        const FontSizeTile(),
                      ],
                    ),
                    0,
                  ),
                  const SizedBox(height: AppSizes.xxl),

                  // 2. Reader.
                  _reveal(
                    SettingsSection(
                      title: l10n.settingsSectionReader,
                      children: readerSettingsTiles(context: context, ref: ref),
                    ),
                    1,
                  ),
                  const SizedBox(height: AppSizes.xxl),

                  // 3. Sources.
                  _reveal(const SourcesSection(), 2),
                  const SizedBox(height: AppSizes.xxl),

                  // 4. Downloads and storage.
                  _reveal(
                    SettingsSection(
                      title: l10n.settingsSectionStorage,
                      children: <Widget>[
                        const CacheTile(),
                        ...downloadSettingsTiles(context: context, ref: ref),
                      ],
                    ),
                    3,
                  ),
                  const SizedBox(height: AppSizes.xxl),

                  // 5. Notifications.
                  _reveal(
                    SettingsSection(
                      title: l10n.settingsSectionNotifications,
                      // ignore: sort_child_properties_last
                      children: notificationSettingsTiles(
                        context: context,
                        ref: ref,
                      ),
                      footer: Text(
                        l10n.settingsNotificationsNote,
                        style: AppTextStyles.label.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    4,
                  ),
                  const SizedBox(height: AppSizes.xxl),

                  // 6. Account sync (signed-in only).
                  if (signedIn) ...<Widget>[
                    _reveal(const SyncSettingsSection(), 5),
                    const SizedBox(height: AppSizes.xxl),
                  ],

                  // 7. About.
                  _reveal(
                    _AboutSection(version: _versionLabel(ref)),
                    signedIn ? 6 : 5,
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _versionLabel(WidgetRef ref) {
    final PackageInfo? info = ref.watch(packageInfoProvider).value;
    if (info == null) return '';
    return '${info.version} (${info.buildNumber})';
  }

  Widget _reveal(Widget child, int order) {
    return child
        .animate(delay: Duration(milliseconds: 60 * order))
        .fadeIn(duration: 380.ms, curve: Curves.easeOut)
        .slideY(begin: 0.035, duration: 380.ms, curve: Curves.easeOutCubic);
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.version});

  final String version;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return SettingsSection(
      title: l10n.settingsSectionAbout,
      // ignore: sort_child_properties_last
      children: <Widget>[
        SettingsTile(
          icon: PhosphorIconsRegular.bookOpen,
          title: l10n.appName,
          subtitle: version.isEmpty ? null : l10n.settingsVersion(version),
          showChevron: false,
        ),
        SettingsTile(
          icon: PhosphorIconsRegular.bookOpen,
          title: l10n.aboutTerms,
          onTap: () => context.push(AppRoutes.terms),
        ),
        SettingsTile(
          icon: PhosphorIconsRegular.shieldCheck,
          title: l10n.aboutPrivacy,
          onTap: () => context.push(AppRoutes.privacy),
        ),
      ],
      footer: version.isEmpty
          ? null
          : Center(
              child: Text(
                l10n.settingsAboutFooter(version),
                textAlign: TextAlign.center,
                style: AppTextStyles.label.copyWith(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
    );
  }
}
