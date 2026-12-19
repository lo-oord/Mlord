import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/storage/app_image_cache.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/sub_page_header.dart';
import '../../settings/presentation/widgets/settings_section.dart';
import '../../settings/presentation/widgets/settings_tile.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../application/avatar_service.dart';
import '../application/birth_date.dart';
import '../application/countries.dart';
import '../application/username_rules.dart';
import '../domain/account_auth_state.dart';
import '../domain/account_profile.dart';
import '../domain/auth_repository.dart';
import 'widgets/account_avatar.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/birth_date_field.dart';
import 'widgets/country_field.dart';
import 'widgets/username_field.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  static const String _completionHiddenKey = 'profile.completion.hidden';

  bool _avatarBusy = false;
  bool _completionHidden = false;

  void _hideCompletion() {
    setState(() => _completionHidden = true);
    unawaited(
      ref.read(sharedPreferencesProvider).setBool(_completionHiddenKey, true),
    );
  }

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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                onPressed: () => context.push(AppRoutes.login),
                              ),
                              const SizedBox(height: AppSizes.sm),
                              AuthButton(
                                label: l10n.authSignUp,
                                onPressed: () =>
                                    context.push(AppRoutes.register),
                                variant: AuthButtonVariant.secondary,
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

    final bool showCompletion =
        !_completionHidden &&
        !(ref
                .read(sharedPreferencesProvider)
                .getBool(_completionHiddenKey) ??
            false) &&
        (!profile.hasPhoto || profile.bio.isEmpty);
    final String? nextChange = profile.canChangeUsername
        ? null
        : _formatDate(profile.nextUsernameChangeAt);
    final String countryLabel = _countryLabel(context, profile.country);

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
                  if (showCompletion) ...<Widget>[
                    const SizedBox(height: AppSizes.lg),
                    _CompletionCard(
                      onAction: () => context.push(AppRoutes.onboarding),
                      onHide: _hideCompletion,
                    ),
                  ],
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
                        icon: PhosphorIconsRegular.cake,
                        title: l10n.profileBirthDate,
                        subtitle: profile.birthDate == null
                            ? l10n.profileGenderUnset
                            : formatBirthDate(
                                profile.birthDate!,
                                arabic:
                                    Localizations.localeOf(
                                      context,
                                    ).languageCode ==
                                    'ar',
                              ),
                        onTap: _editBirthDate,
                      ),
                      SettingsTile(
                        icon: PhosphorIconsRegular.globe,
                        title: l10n.authCountry,
                        subtitle: countryLabel,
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
                        icon: PhosphorIconsRegular.shieldCheck,
                        title: l10n.profileSecurity,
                        subtitle: l10n.profileChangeEmailSubtitle,
                        onTap: () => context.push(AppRoutes.security),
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

  String _countryLabel(BuildContext context, String? code) {
    final CountryInfo? country = countryByCode(code);
    if (country == null) return context.l10n.profileGenderUnset;
    final String language = Localizations.localeOf(context).languageCode;
    return '${country.flag}  ${country.nameFor(language)}';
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
    final int? selectedPreset = ref
        .read(accountProvider)
        .profile
        ?.presetAvatarIndex;
    final bool hasAvatar =
        (ref.read(accountProvider).profile?.hasPhoto ?? false);

    final Object? choice = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXl),
        ),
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
                          onTap: () => Navigator.of(sheetContext).pop(preset.index),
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
      final String path = await ref
          .read(accountProvider.notifier)
          .uploadAvatar(bytes, 'image/jpeg');
      await ref.read(accountProvider.notifier).updateProfile(avatarUrl: path);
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
    setState(() => _avatarBusy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .updateProfile(avatarUrl: 'preset:$index');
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
    setState(() => _avatarBusy = true);
    try {
      await ref.read(accountProvider.notifier).updateProfile(clearAvatar: true);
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
    int maxLength = 30,
    int maxLines = 1,
    String? hint,
    String? Function(String value)? validator,
    String? Function(String value)? errorText,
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
                    TextField(
                      controller: controller,
                      autofocus: true,
                      maxLength: maxLength,
                      maxLines: maxLines,
                      style: AppTextStyles.body,
                      onChanged: (_) => setDialogState(() {}),
                      buildCounter:
                          (
                            BuildContext context, {
                            required int currentLength,
                            required bool isFocused,
                            int? maxLength,
                          }) => null,
                      decoration: authInputDecoration(
                        dialogContext,
                        label: label,
                        hintText: hint,
                        errorText: showError
                            ? (errorText != null
                                ? errorText(value)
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
    DateTime? birthDate,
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
            birthDate: birthDate,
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
      maxLength: 30,
      validator: (String value) => value.length >= 2 && value.length <= 30,
      errorText: (String value) => value.length < 2
          ? l10n.authDisplayNameMin
          : l10n.authDisplayNameTooLong,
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

  Future<void> _editBirthDate() async {
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final AppLocalizations l10n = context.l10n;
    final DateTime? picked = await showBirthDatePicker(
      context,
      initial: profile.birthDate,
    );
    if (picked == null || !mounted) return;
    if (!canRegisterWithBirthDate(picked)) {
      AppToast.error(context, l10n.authBirthDateUnderage);
      return;
    }
    await _saveProfile(birthDate: picked);
  }

  Future<void> _editCountry() async {
    final CountryInfo? picked = await showCountryPicker(context);
    if (picked == null || !mounted) return;
    await _saveProfile(country: picked.code);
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
      AppToast.info(
        context,
        context.l10n.profileUsernameNextChange(_formatDate(next)),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _ChangeUsernameDialog(current: profile.username),
    );
  }
}

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({required this.onAction, required this.onHide});

  final VoidCallback onAction;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.profileCompletionTitle,
            style: AppTextStyles.body.copyWith(
              fontSize: 13.5,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(40),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    l10n.profileCompletionAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              TextButton(
                onPressed: onHide,
                child: Text(
                  l10n.profileCompletionHide,
                  style: AppTextStyles.label.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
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
