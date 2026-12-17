import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/storage/app_image_cache.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/sub_page_header.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../application/avatar_service.dart';
import '../domain/account_auth_state.dart';
import '../domain/account_profile.dart';
import '../domain/auth_repository.dart';
import 'widgets/account_avatar.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/genre_selector.dart';

/// Optional one-time step after the first successful sign-in: avatar, favorite
/// genres and bio. Both actions can be skipped safely.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final TextEditingController _bio = TextEditingController();
  Set<String> _genres = <String>{};
  bool _initialized = false;
  bool _busy = false;
  bool _uploading = false;

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  void _syncFromProfile(AccountProfile? profile) {
    if (_initialized || profile == null) return;
    _initialized = true;
    _bio.text = profile.bio;
    _genres = profile.favoriteGenres.toSet();
  }

  Future<void> _uploadPhoto() async {
    if (_uploading || _busy) return;
    final AppLocalizations l10n = context.l10n;
    final AccountAuthState account = ref.read(accountProvider);
    final AccountProfile? profile = account.profile;
    if (profile == null) return;
    setState(() => _uploading = true);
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
      AppToast.error(
        context,
        failure.code == 'permission'
            ? l10n.profilePhotoPermission
            : l10n.profilePhotoFailed,
      );
    } on Object {
      if (!mounted) return;
      AppToast.error(context, l10n.profilePhotoFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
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

  Future<void> _selectPreset(int index) async {
    if (_uploading || _busy) return;
    final AccountProfile? profile = ref.read(accountProvider).profile;
    if (profile == null) return;
    final String? oldPath = profile.storageAvatarPath;
    try {
      await ref
          .read(accountProvider.notifier)
          .updateProfile(avatarUrl: 'preset:$index');
      if (oldPath != null) {
        await ref.read(accountProvider.notifier).removeAvatarObject(oldPath);
        await _evictAvatar(oldPath);
      }
    } on Object catch (error) {
      if (!mounted) return;
      final AppLocalizations l10n = context.l10n;
      AppToast.error(
        context,
        error is AuthFailure
            ? (error.code == 'network' ? l10n.authErrorNetwork : l10n.profilePhotoFailed)
            : l10n.profilePhotoFailed,
      );
    }
  }

  Future<void> _finish({required bool save}) async {
    if (_busy) return;
    final AccountAuthState account = ref.read(accountProvider);
    final AccountProfile? profile = account.profile;
    final String? uid = account.uid;
    if (profile == null || uid == null) {
      if (mounted) context.go(AppRoutes.settings);
      return;
    }
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      if (save) {
        final String bio = _bio.text.trim();
        final List<String> genres = favoriteGenreKeys
            .where((String key) => _genres.contains(key))
            .toList(growable: false);
        final bool genresChanged = !_sameGenres(profile.favoriteGenres, genres);
        final bool bioChanged = bio != profile.bio;
        if (genresChanged || bioChanged) {
          await ref
              .read(accountProvider.notifier)
              .updateProfile(
                bio: bioChanged ? bio : null,
                favoriteGenres: genresChanged ? genres : null,
              );
        }
      }
      await ref.read(accountProvider.notifier).markOnboarded(uid);
      if (!mounted) return;
      context.go(AppRoutes.settings);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _sameGenres(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final Set<String> left = a.toSet();
    for (final String item in b) {
      if (!left.contains(item)) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final AccountAuthState account = ref.watch(accountProvider);
    final AccountProfile? profile = account.profile;
    _syncFromProfile(profile);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    if (profile == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.xxl),
              child: Text(
                l10n.authErrorSignInRequired,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SubPageHeader(
              title: l10n.onboardingTitle,
              actions: <Widget>[
                TextButton(
                  onPressed: _busy ? null : () => _finish(save: false),
                  child: Text(
                    l10n.onboardingSkip,
                    style: AppTextStyles.label.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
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
                  Text(
                    l10n.onboardingSubtitle,
                    style: AppTextStyles.body.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSizes.xl),
                  Center(
                    child: AccountAvatar(profile: profile, size: 104),
                  ),
                  const SizedBox(height: AppSizes.md),
                  Center(
                    child: TextButton.icon(
                      onPressed: _uploading || _busy ? null : _uploadPhoto,
                      icon: _uploading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              PhosphorIconsRegular.cameraPlus,
                              size: 18,
                            ),
                      label: Text(
                        _uploading
                            ? l10n.profilePhotoUploading
                            : l10n.onboardingPhoto,
                        style: AppTextStyles.label.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSizes.sm,
                    runSpacing: AppSizes.sm,
                    children: <Widget>[
                      for (final AvatarPreset preset in avatarPresets)
                        _PresetButton(
                          preset: preset,
                          selected:
                              profile.presetAvatarIndex == preset.index,
                          onTap: _uploading || _busy
                              ? null
                              : () => _selectPreset(preset.index),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.xxl),
                  Text(
                    l10n.onboardingGenres,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 16,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSizes.md),
                  GenreSelector(
                    selected: _genres,
                    onChanged: (Set<String> next) {
                      if (_uploading || _busy) return;
                      setState(() => _genres = next);
                    },
                  ),
                  const SizedBox(height: AppSizes.xxl),
                  Text(
                    l10n.onboardingBio,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 16,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSizes.md),
                  TextField(
                    controller: _bio,
                    enabled: !_busy,
                    maxLength: 160,
                    maxLines: 3,
                    minLines: 2,
                    style: AppTextStyles.body,
                    decoration: authInputDecoration(
                      context,
                      label: l10n.onboardingBio,
                      hintText: l10n.profileBioHint,
                    ),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  AuthButton(
                    label: l10n.onboardingDone,
                    onPressed: _busy ? null : () => _finish(save: true),
                    loading: _busy,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetButton extends StatelessWidget {
  const _PresetButton({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AvatarPreset preset;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 46,
        height: 46,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: ClipOval(child: AvatarPresetView(index: preset.index)),
      ),
    );
  }
}
