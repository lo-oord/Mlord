import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show UserIdentity;

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/storage/app_image_cache.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/sub_page_header.dart';
import '../../settings/presentation/widgets/settings_section.dart';
import '../../settings/presentation/widgets/settings_tile.dart';
import '../../sync/application/sync_controller.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../application/auth_validators.dart';
import '../application/avatar_service.dart';
import '../application/username_rules.dart';
import '../domain/account_auth_state.dart';
import '../domain/account_profile.dart';
import '../domain/auth_repository.dart';
import 'widgets/account_avatar.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/genre_selector.dart';
import 'widgets/username_field.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _avatarBusy = false;
  bool _googleBusy = false;
  bool _accountBusy = false;

  @override
  Widget build(BuildContext context) {
    final AccountAuthState account = ref.watch(accountProvider);
    final AccountProfile? profile = account.profile;
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    if (profile == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              SubPageHeader(title: l10n.profileTitle),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.xxl),
                    child: account.status == AccountStatus.guest
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                l10n.accountGuestTitle,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.title.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: AppSizes.lg),
                              AuthButton(
                                label: l10n.authSignIn,
                                onPressed: () =>
                                    context.push(AppRoutes.login),
                              ),
                            ],
                          )
                        : AppStateView(
                            icon: PhosphorIconsRegular.warning,
                            title: l10n.authErrorNetwork,
                            description: l10n.profileProfileUpdated,
                            onRetry: () =>
                                ref.read(accountProvider.notifier).refresh(),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final List<String> identities =
        account.user?.identities
            ?.map((UserIdentity identity) => identity.provider)
            .toList(growable: false) ??
        const <String>[];
    final bool hasEmailIdentity =
        identities.isEmpty || identities.contains('email');
    final bool googleLinked = identities.contains('google');
    final String genresLabel = profile.favoriteGenres
        .map((String key) => favoriteGenreLabel(l10n, key))
        .join(AppStrings.genresSeparator);
    final String? nextChange = profile.canChangeUsername
        ? null
        : _formatDate(profile.nextUsernameChangeAt);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SubPageHeader(title: l10n.profileTitle),
            Expanded(
              child: ListView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pageHorizontalPadding,
                  AppSizes.xs,
                  AppSizes.pageHorizontalPadding,
                  AppSizes.xxxl,
                ),
                children: <Widget>[
                  _ProfileHeader(
                    profile: profile,
                    busy: _avatarBusy,
                    onTapAvatar: _openAvatarSheet,
                  ),
                  const SizedBox(height: AppSizes.xl),
                  SettingsSection(
                    title: l10n.profileInfoSection,
                    children: <Widget>[
                      SettingsTile(
                        icon: PhosphorIconsRegular.smiley,
                        title: l10n.authDisplayName,
                        subtitle: profile.displayName,
                        onTap: _editDisplayName,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.user,
                        title: l10n.authUsername,
                        subtitle: nextChange == null
                            ? profile.handle
                            : '${profile.handle}\n${l10n.profileUsernameNextChange(nextChange)}',
                        onTap: _changeUsername,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.chatCircle,
                        title: l10n.onboardingBio,
                        subtitle: profile.bio.isEmpty
                            ? l10n.profileBioHint
                            : profile.bio,
                        onTap: _editBio,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.heart,
                        title: l10n.profileGenres,
                        subtitle: genresLabel.isEmpty ? null : genresLabel,
                        onTap: _editGenres,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.globe,
                        title: l10n.profileCountry,
                        subtitle: profile.country ?? l10n.profileGenderUnset,
                        onTap: _editCountry,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.genderMale,
                        title: l10n.profileGender,
                        subtitle: _genderLabel(l10n, profile.gender),
                        onTap: _editGender,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.xxl),
                  SettingsSection(
                    title: l10n.profileAccountSection,
                    children: <Widget>[
                      SettingsTile(
                        icon: PhosphorIconsRegular.envelopeSimple,
                        title: l10n.profileEmail,
                        subtitle:
                            '${_maskEmail(account.email ?? '')} • ${account.user?.emailConfirmedAt != null ? l10n.profileEmailVerified : l10n.profileEmailUnverified}',
                        showChevron: false,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.clock,
                        title: l10n.profileJoined(
                          _formatDate(profile.createdAt),
                        ),
                        showChevron: false,
                      ),
                      if (hasEmailIdentity)
                        SettingsTile(
                          icon: PhosphorIconsRegular.envelope,
                          title: l10n.profileChangeEmail,
                          subtitle: l10n.profileChangeEmailSubtitle,
                          onTap: _changeEmail,
                        ),
                      if (hasEmailIdentity)
                        SettingsTile(
                          icon: PhosphorIconsRegular.key,
                          title: l10n.profileChangePassword,
                          onTap: _changePassword,
                        ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.downloadSimple,
                        title: l10n.syncExportTitle,
                        subtitle: l10n.syncExportSubtitle,
                        onTap: _accountBusy ? null : _exportData,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.xxl),
                  SettingsSection(
                    title: l10n.profileConnectionsSection,
                    children: <Widget>[
                      SettingsTile(
                        icon: PhosphorIconsRegular.googleLogo,
                        title: 'Google',
                        subtitle: googleLinked
                            ? l10n.profileGoogleLinked
                            : l10n.profileGoogleNotLinked,
                        showChevron: false,
                        trailing: TextButton(
                          onPressed: _googleBusy
                              ? null
                              : () => _toggleGoogle(googleLinked),
                          child: Text(
                            googleLinked
                                ? l10n.profileUnlinkGoogle
                                : l10n.profileLinkGoogle,
                            style: AppTextStyles.label.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: googleLinked
                                  ? scheme.error
                                  : scheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.xxl),
                  SettingsSection(
                    title: l10n.profileDangerSection,
                    children: <Widget>[
                      SettingsTile(
                        icon: PhosphorIconsRegular.signOut,
                        title: l10n.profileSignOut,
                        onTap: _accountBusy ? null : _signOut,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.trashSimple,
                        title: l10n.profileDeleteAccount,
                        onTap: _accountBusy ? null : _deleteAccount,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _maskEmail(String email) {
    final int at = email.indexOf('@');
    if (at <= 1) return email;
    final String local = email.substring(0, at);
    final int visible = local.length <= 3 ? 1 : 2;
    final String hidden = '•' * (local.length - visible).clamp(1, 6);
    return '${local.substring(0, visible)}$hidden${email.substring(at)}';
  }

  String _formatDate(DateTime? value) {
    if (value == null) return '';
    final DateTime local = value.toLocal();
    final String month = local.month.toString().padLeft(2, '0');
    final String day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  String _genderLabel(AppLocalizations l10n, String? gender) {
    return switch (gender) {
      'male' => l10n.profileGenderMale,
      'female' => l10n.profileGenderFemale,
      'other' => l10n.profileGenderOther,
      _ => l10n.profileGenderUnset,
    };
  }

  Future<void> _evictAvatar(String path) async {
    try {
      await AppImageCache.manager.removeFile('avatar:$path');
    } on Object {
      // The old file is gone; a stale cache entry is harmless.
    }
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }

  Future<void> _openAvatarSheet() async {
    if (_avatarBusy) return;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final int? selectedPreset = ref.read(accountProvider).profile?.presetAvatarIndex;
    final bool hasAvatar =
        (ref.read(accountProvider).profile?.avatarUrl ?? '').isNotEmpty;

    final Object? choice = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSizes.xl,
              AppSizes.lg,
              AppSizes.xl,
              AppSizes.lg + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.profileEditAvatar,
                    style: AppTextStyles.title.copyWith(color: scheme.onSurface),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      PhosphorIconsRegular.image,
                      color: scheme.primary,
                    ),
                    title: Text(
                      l10n.profileUploadPhoto,
                      style: AppTextStyles.body.copyWith(color: scheme.onSurface),
                    ),
                    onTap: () => Navigator.of(sheetContext).pop('upload'),
                  ),
                  if (hasAvatar)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        PhosphorIconsRegular.trashSimple,
                        color: scheme.error,
                      ),
                      title: Text(
                        l10n.profileRemoveAvatar,
                        style: AppTextStyles.body.copyWith(color: scheme.error),
                      ),
                      onTap: () => Navigator.of(sheetContext).pop('remove'),
                    ),
                  const SizedBox(height: AppSizes.md),
                  Text(
                    l10n.profilePresetAvatars,
                    style: AppTextStyles.label.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSizes.md),
                  Wrap(
                    spacing: AppSizes.sm,
                    runSpacing: AppSizes.sm,
                    children: <Widget>[
                      for (final AvatarPreset preset in avatarPresets)
                        GestureDetector(
                          onTap: () =>
                              Navigator.of(sheetContext).pop(preset.index),
                          child: Container(
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selectedPreset == preset.index
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                                width: selectedPreset == preset.index ? 2.5 : 1,
                              ),
                            ),
                            child: ClipOval(
                              child: AvatarPresetView(index: preset.index),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.md),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || choice == null) return;
    if (choice == 'upload') {
      await _uploadAvatar();
    } else if (choice == 'remove') {
      await _removeAvatar();
    } else if (choice is int) {
      await _selectPreset(choice);
    }
  }

  Future<void> _uploadAvatar() async {
    if (_avatarBusy) return;
    final AppLocalizations l10n = context.l10n;
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    setState(() => _avatarBusy = true);
    try {
      final Uint8List? bytes = await const AvatarService().pickAndPrepare(
        cropTitle: l10n.profileEditAvatar,
      );
      if (bytes == null || !mounted) return;
      final String? oldPath = profile.storageAvatarPath;
      final String path = await ref
          .read(accountProvider.notifier)
          .uploadAvatar(bytes, 'image/jpeg');
      await ref.read(accountProvider.notifier).updateProfile(avatarUrl: path);
      if (oldPath != null && oldPath != path) {
        await ref.read(accountProvider.notifier).removeAvatarObject(oldPath);
        await _evictAvatar(oldPath);
      }
      if (!mounted) return;
      AppToast.success(context, l10n.profilePhotoUpdated);
    } on AuthFailure catch (failure) {
      if (!mounted || failure.code == 'cancelled') return;
      AppToast.error(context, _avatarErrorMessage(l10n, failure));
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, _avatarErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  String _avatarErrorMessage(AppLocalizations l10n, Object error) {
    if (error is AuthFailure) {
      if (error.code == 'permission') return l10n.profilePhotoPermission;
      if (error.code == 'network') return l10n.authErrorNetwork;
    }
    return l10n.profilePhotoFailed;
  }

  Future<void> _selectPreset(int index) async {
    if (_avatarBusy) return;
    final AppLocalizations l10n = context.l10n;
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final String? oldPath = profile.storageAvatarPath;
    setState(() => _avatarBusy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .updateProfile(avatarUrl: 'preset:$index');
      if (oldPath != null) {
        await ref.read(accountProvider.notifier).removeAvatarObject(oldPath);
        await _evictAvatar(oldPath);
      }
      if (!mounted) return;
      AppToast.success(context, l10n.profilePhotoUpdated);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, _avatarErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<void> _removeAvatar() async {
    if (_avatarBusy) return;
    final AppLocalizations l10n = context.l10n;
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null || profile.avatarUrl == null) return;
    final String? oldPath = profile.storageAvatarPath;
    setState(() => _avatarBusy = true);
    try {
      await ref.read(accountProvider.notifier).updateProfile(clearAvatar: true);
      if (oldPath != null) {
        await ref.read(accountProvider.notifier).removeAvatarObject(oldPath);
        await _evictAvatar(oldPath);
      }
      if (!mounted) return;
      AppToast.success(context, l10n.profilePhotoUpdated);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, _avatarErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<String?> _promptText({
    required String title,
    required String initial,
    required String label,
    int maxLength = 40,
    int maxLines = 1,
    String? hint,
    String? helper,
    bool Function(String value)? validator,
  }) async {
    final TextEditingController controller = TextEditingController(
      text: initial,
    );
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            final String value = controller.text.trim();
            final bool valid = validator != null
                ? validator(value)
                : value.isNotEmpty && value.length <= maxLength;
            final bool showError = value.isNotEmpty && !valid;
            final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
            final AppLocalizations l10n = dialogContext.l10n;
            return AlertDialog(
              title: Text(
                title,
                style: AppTextStyles.title.copyWith(color: scheme.onSurface),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (helper != null) ...<Widget>[
                      Text(
                        helper,
                        style: AppTextStyles.label.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                    ],
                    TextField(
                      controller: controller,
                      autofocus: true,
                      maxLength: maxLength,
                      maxLines: maxLines,
                      style: AppTextStyles.body,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: authInputDecoration(
                        dialogContext,
                        label: label,
                        hintText: hint,
                        errorText: showError
                            ? (validator != null &&
                                      label == l10n.profileNewEmail
                                  ? l10n.authEmailInvalid
                                  : l10n.authDisplayNameTooLong)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: valid
                      ? () => Navigator.of(dialogContext).pop(value)
                      : null,
                  child: Text(l10n.profileSave),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    return result;
  }

  Future<void> _saveProfile({
    String? displayName,
    String? bio,
    List<String>? favoriteGenres,
    String? country,
    String? gender,
  }) async {
    final AppLocalizations l10n = context.l10n;
    try {
      await ref
          .read(accountProvider.notifier)
          .updateProfile(
            displayName: displayName,
            bio: bio,
            favoriteGenres: favoriteGenres,
            country: country,
            gender: gender,
          );
      if (!mounted) return;
      AppToast.success(context, l10n.profileProfileUpdated);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    }
  }

  Future<void> _editDisplayName() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final AppLocalizations l10n = context.l10n;
    final String? result = await _promptText(
      title: l10n.profileEditDisplayName,
      initial: profile.displayName,
      label: l10n.authDisplayName,
      maxLength: 40,
    );
    if (result == null || !mounted) return;
    await _saveProfile(displayName: result);
  }

  Future<void> _editBio() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final AppLocalizations l10n = context.l10n;
    final String? result = await _promptText(
      title: l10n.profileEditBio,
      initial: profile.bio,
      label: l10n.onboardingBio,
      hint: l10n.profileBioHint,
      maxLength: 160,
      maxLines: 4,
      validator: (String value) => value.length <= 160,
    );
    if (result == null || !mounted) return;
    await _saveProfile(bio: result);
  }

  Future<void> _editCountry() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final AppLocalizations l10n = context.l10n;
    final String? result = await _promptText(
      title: l10n.profileEditCountry,
      initial: profile.country ?? '',
      label: l10n.profileEditCountry,
      maxLength: 56,
      validator: (String value) => value.length <= 56,
    );
    if (result == null || !mounted) return;
    await _saveProfile(country: result);
  }

  Future<void> _editGenres() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    Set<String> selected = profile.favoriteGenres.toSet();
    final Set<String>? picked = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.xl,
              AppSizes.lg,
              AppSizes.xl,
              AppSizes.xl,
            ),
            child: StatefulBuilder(
              builder: (BuildContext sheetContext, StateSetter setSheetState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.profileEditGenres,
                      style: AppTextStyles.title.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    GenreSelector(
                      selected: selected,
                      onChanged: (Set<String> next) =>
                          setSheetState(() => selected = next),
                    ),
                    const SizedBox(height: AppSizes.xl),
                    AuthButton(
                      label: l10n.profileSave,
                      onPressed: () =>
                          Navigator.of(sheetContext).pop(selected),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    final List<String> ordered = favoriteGenreKeys
        .where((String key) => picked.contains(key))
        .toList(growable: false);
    await _saveProfile(favoriteGenres: ordered);
  }

  Future<void> _editGender() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final AppLocalizations l10n = context.l10n;
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
        final List<(String, String)> options = <(String, String)>[
          ('', l10n.profileGenderUnset),
          ('male', l10n.profileGenderMale),
          ('female', l10n.profileGenderFemale),
          ('other', l10n.profileGenderOther),
        ];
        return SimpleDialog(
          title: Text(
            l10n.profileEditGender,
            style: AppTextStyles.title.copyWith(color: scheme.onSurface),
          ),
          children: <Widget>[
            for (final (String value, String label) in options)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(value),
                child: Row(
                  children: <Widget>[
                    Icon(
                      (profile.gender ?? '') == value
                          ? PhosphorIconsFill.checkCircle
                          : PhosphorIconsRegular.circle,
                      size: 19,
                      color: (profile.gender ?? '') == value
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Text(
                        label,
                        style: AppTextStyles.body.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
    if (result == null || !mounted) return;
    await _saveProfile(gender: result);
  }

  Future<void> _changeUsername() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    if (!profile.canChangeUsername) {
      final DateTime? next = profile.nextUsernameChangeAt;
      final String date = _formatDate(next);
      AppToast.info(
        context,
        context.l10n.profileUsernameNextChange(date),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _ChangeUsernameDialog(current: profile.username),
    );
  }

  Future<void> _changeEmail() async {
    final AppLocalizations l10n = context.l10n;
    final String? result = await _promptText(
      title: l10n.profileChangeEmail,
      initial: '',
      label: l10n.profileNewEmail,
      hint: 'name@example.com',
      helper: l10n.profileChangeEmailSubtitle,
      maxLength: 254,
      validator: isValidEmail,
    );
    if (result == null || !mounted) return;
    try {
      await ref.read(accountProvider.notifier).changeEmail(result);
      if (!mounted) return;
      AppToast.success(context, l10n.profileChangeEmailSent);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    }
  }

  Future<void> _changePassword() async {
    final AppLocalizations l10n = context.l10n;
    final ({String current, String next})? result = await showDialog<
      ({String current, String next})
    >(
      context: context,
      builder: (BuildContext dialogContext) => const _ChangePasswordDialog(),
    );
    if (result == null || !mounted) return;
    try {
      await ref
          .read(accountProvider.notifier)
          .changePassword(
            currentPassword: result.current,
            newPassword: result.next,
          );
      if (!mounted) return;
      AppToast.success(context, l10n.profileChangePasswordDone);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    }
  }

  Future<void> _toggleGoogle(bool linked) async {
    if (_googleBusy) return;
    final AppLocalizations l10n = context.l10n;
    if (!SupabaseConfig.googleEnabled) {
      AppToast.error(context, l10n.authGoogleNotConfigured);
      return;
    }
    if (linked) {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(
            l10n.profileUnlinkGoogleTitle,
            style: AppTextStyles.title.copyWith(
              color: Theme.of(dialogContext).colorScheme.onSurface,
            ),
          ),
          content: Text(l10n.profileUnlinkGoogleMessage),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.profileUnlinkGoogle),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _googleBusy = true);
    try {
      if (linked) {
        await ref.read(accountProvider.notifier).unlinkGoogle();
      } else {
        await ref.read(accountProvider.notifier).linkGoogle();
      }
      if (!mounted) return;
      AppToast.success(
        context,
        linked ? l10n.profileUnlinkGoogleSuccess : l10n.profileLinkGoogleSuccess,
      );
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == 'cancelled') {
        return;
      } else if (failure.code == 'google_unavailable') {
        AppToast.error(context, l10n.authErrorGoogleUnavailable);
      } else if (failure.code == 'google_config') {
        AppToast.error(context, l10n.authErrorGoogleConfig);
      } else if (failure.code == 'last_identity') {
        AppToast.error(context, l10n.authErrorLastIdentity);
      } else {
        AppToast.error(context, l10n.profileLinkGoogleFailed);
      }
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _exportData() async {
    final AppLocalizations l10n = context.l10n;
    try {
      final String json =
          ref.read(syncControllerProvider.notifier).buildExportJson();
      final Directory dir = await getTemporaryDirectory();
      final File file = File(
        '${dir.path}/mlord-data-${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(json, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'application/json')],
          text: l10n.syncExportShareText,
        ),
      );
    } on Object {
      if (!mounted) return;
      AppToast.error(context, l10n.syncExportFailed);
    }
  }

  Future<void> _signOut() async {
    final AppLocalizations l10n = context.l10n;
    _SignOutChoice selected = _SignOutChoice.keepLocal;
    final _SignOutChoice? choice = await showDialog<_SignOutChoice>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            return AlertDialog(
              title: Text(
                l10n.profileSignOutTitle,
                style: AppTextStyles.title.copyWith(color: scheme.onSurface),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.profileSignOutChooseMessage),
                  const SizedBox(height: AppSizes.sm),
                  _SignOutOption(
                    title: l10n.profileSignOutKeepLocal,
                    description: l10n.profileSignOutKeepLocalDesc,
                    selected: selected == _SignOutChoice.keepLocal,
                    onTap: () => setDialogState(
                      () => selected = _SignOutChoice.keepLocal,
                    ),
                  ),
                  const SizedBox(height: AppSizes.xs),
                  _SignOutOption(
                    title: l10n.profileSignOutWipeLocal,
                    description: l10n.profileSignOutWipeLocalDesc,
                    selected: selected == _SignOutChoice.wipeLocal,
                    onTap: () => setDialogState(
                      () => selected = _SignOutChoice.wipeLocal,
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(selected),
                  child: Text(l10n.profileSignOut),
                ),
              ],
            );
          },
        );
      },
    );
    if (choice == null || !mounted) return;
    setState(() => _accountBusy = true);
    final SyncController sync = ref.read(syncControllerProvider.notifier);
    try {
      final int pending = await sync.flushBeforeSignOut();
      if (!mounted) return;
      if (pending > 0) {
        final bool? proceed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
            return AlertDialog(
              title: Text(
                l10n.profileSignOutPendingTitle,
                style: AppTextStyles.title.copyWith(color: scheme.onSurface),
              ),
              content: Text(l10n.profileSignOutPendingMessage(pending)),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(l10n.profileSignOutAnyway),
                ),
              ],
            );
          },
        );
        if (proceed != true || !mounted) return;
      }
      await ref.read(accountProvider.notifier).signOut();
      await sync.completeSignOut(
        wipeLocal: choice == _SignOutChoice.wipeLocal,
      );
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.settings);
      }
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<void> _deleteAccount() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    final bool? warning = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(
          l10n.profileDeleteWarningTitle,
          style: AppTextStyles.title.copyWith(
            color: Theme.of(dialogContext).colorScheme.onSurface,
          ),
        ),
        content: Text(l10n.profileDeleteWarningMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.profileDeleteContinue),
          ),
        ],
      ),
    );
    if (warning != true || !mounted) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => _DeleteAccountDialog(
        handle: profile.handle,
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _accountBusy = true);
    try {
      await ref.read(accountProvider.notifier).deleteAccount();
      await ref.read(syncControllerProvider.notifier).onAccountDeleted();
      if (!mounted) return;
      AppToast.success(context, l10n.profileDeleteDone);
      context.go(AppRoutes.settings);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }
}

enum _SignOutChoice { keepLocal, wipeLocal }

class _SignOutOption extends StatelessWidget {
  const _SignOutOption({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.4)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  selected
                      ? PhosphorIconsFill.checkCircle
                      : PhosphorIconsRegular.circle,
                  size: 19,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTextStyles.title.copyWith(
                        fontSize: 14.5,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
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

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.profile,
    required this.busy,
    required this.onTapAvatar,
  });

  final AccountProfile profile;
  final bool busy;
  final VoidCallback onTapAvatar;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Column(
      children: <Widget>[
        GestureDetector(
          onTap: busy ? null : onTapAvatar,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              AccountAvatar(
                profile: profile,
                fallbackInitial: profile.initial,
                size: 108,
              ),
              PositionedDirectional(
                end: -2,
                bottom: -2,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 2.5),
                  ),
                  child: busy
                      ? Padding(
                          padding: const EdgeInsets.all(8),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimary,
                          ),
                        )
                      : Icon(
                          PhosphorIconsRegular.cameraPlus,
                          size: 17,
                          color: scheme.onPrimary,
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          profile.displayName,
          textAlign: TextAlign.center,
          style: AppTextStyles.display.copyWith(
            fontSize: 24,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        Text(
          profile.handle,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ChangeUsernameDialog extends ConsumerStatefulWidget {
  const _ChangeUsernameDialog({required this.current});

  final String current;

  @override
  ConsumerState<_ChangeUsernameDialog> createState() =>
      _ChangeUsernameDialogState();
}

class _ChangeUsernameDialogState extends ConsumerState<_ChangeUsernameDialog> {
  final TextEditingController _controller = TextEditingController();
  UsernameCheckState _state = UsernameCheckState.idle;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSave =>
      !_busy &&
      _state == UsernameCheckState.available &&
      sanitizeUsername(_controller.text) != widget.current;

  Future<void> _save() async {
    if (!_canSave) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .changeUsername(sanitizeUsername(_controller.text));
      if (!mounted) return;
      AppToast.success(context, l10n.profileUsernameChanged);
      Navigator.of(context).pop();
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return AlertDialog(
      title: Text(
        l10n.authUsername,
        style: AppTextStyles.title.copyWith(color: scheme.onSurface),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UsernameField(
              controller: _controller,
              enabled: !_busy,
              checkInitial: false,
              onStateChanged: (UsernameCheckState state) {
                if (mounted) setState(() => _state = state);
              },
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _canSave ? _save : null,
          child: _busy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.onPrimary,
                  ),
                )
              : Text(l10n.profileSave),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  @override
  void initState() {
    super.initState();
    _current.addListener(_onChanged);
    _next.addListener(_onChanged);
    _confirm.addListener(_onChanged);
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  bool get _valid =>
      _current.text.isNotEmpty &&
      _next.text.length >= 8 &&
      _confirm.text == _next.text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return AlertDialog(
      title: Text(
        l10n.profileChangePassword,
        style: AppTextStyles.title.copyWith(color: scheme.onSurface),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthPasswordField(
              controller: _current,
              label: l10n.profileCurrentPassword,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSizes.md),
            AuthPasswordField(
              controller: _next,
              label: l10n.profileNewPassword,
              textInputAction: TextInputAction.next,
              helperText: _next.text.isNotEmpty && _next.text.length < 8
                  ? l10n.authPasswordMin
                  : null,
            ),
            PasswordStrengthBar(password: _next.text),
            const SizedBox(height: AppSizes.md),
            AuthPasswordField(
              controller: _confirm,
              label: l10n.authConfirmPassword,
              errorText: _confirm.text.isNotEmpty && _confirm.text != _next.text
                  ? l10n.authPasswordMismatch
                  : null,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _valid
              ? () => Navigator.of(context).pop((
                  current: _current.text,
                  next: _next.text,
                ))
              : null,
          child: Text(l10n.profileSave),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.handle});

  final String handle;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _matches =>
      _controller.text.trim().toLowerCase() == widget.handle.toLowerCase();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return AlertDialog(
      title: Text(
        l10n.profileDeleteConfirmTitle,
        style: AppTextStyles.title.copyWith(color: scheme.onSurface),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.profileDeleteConfirmMessage(widget.handle),
            style: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSizes.md),
          TextField(
            controller: _controller,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textDirection: TextDirection.ltr,
            style: AppTextStyles.body,
            onChanged: (_) => setState(() {}),
            decoration: authInputDecoration(
              context,
              label: widget.handle,
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: _matches
              ? () => Navigator.of(context).pop(true)
              : null,
          child: Text(l10n.profileDeleteButton),
        ),
      ],
    );
  }
}
