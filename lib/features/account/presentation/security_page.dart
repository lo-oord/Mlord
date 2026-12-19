import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/sub_page_header.dart';
import '../../settings/presentation/widgets/settings_section.dart';
import '../../settings/presentation/widgets/settings_switch_tile.dart';
import '../../settings/presentation/widgets/settings_tile.dart';
import '../../sync/application/sync_controller.dart';
import '../application/account_providers.dart';
import '../application/app_lock.dart';
import '../application/auth_error_messages.dart';
import '../application/auth_validators.dart';
import '../application/password_rules.dart';
import '../domain/account_auth_state.dart';
import '../domain/account_profile.dart';
import '../domain/auth_repository.dart';
import 'widgets/auth_widgets.dart';

class SecurityPage extends ConsumerStatefulWidget {
  const SecurityPage({super.key});

  @override
  ConsumerState<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends ConsumerState<SecurityPage> {
  bool _accountBusy = false;
  bool _googleBusy = false;
  bool _lockBusy = false;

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
              SubPageHeader(title: l10n.profileSecurity),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.xxl),
                    child: account.status == AccountStatus.guest
                        ? AuthButton(
                            label: l10n.authSignIn,
                            onPressed: () => context.push(AppRoutes.login),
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

    final Set<String> identities = account.user?.providerIds ?? const <String>{};
    final bool hasEmailIdentity =
        identities.isEmpty ||
        identities.contains('password') ||
        identities.contains('email');
    final bool googleLinked =
        identities.contains('google.com') || identities.contains('google');
    final AppLockState lock = ref.watch(appLockProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SubPageHeader(title: l10n.profileSecurity),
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
                  SettingsSection(
                    title: l10n.profileAccountSection,
                    children: <Widget>[
                      SettingsTile(
                        icon: PhosphorIconsRegular.envelopeSimple,
                        title: l10n.profileEmail,
                        subtitle:
                            '${_maskEmail(account.email ?? '')} • ${account.emailVerified ? l10n.profileEmailVerified : l10n.profileEmailUnverified}',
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
                          onTap: _accountBusy ? null : _changeEmail,
                        ),
                      if (hasEmailIdentity)
                        SettingsTile(
                          icon: PhosphorIconsRegular.key,
                          title: l10n.profileChangePassword,
                          onTap: _accountBusy ? null : _changePassword,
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
                    title: l10n.profileSecurity,
                    children: <Widget>[
                      SettingsSwitchTile(
                        icon: PhosphorIconsRegular.fingerprint,
                        title: l10n.appLockTitle,
                        subtitle: l10n.appLockDescription,
                        value: lock.enabled,
                        enabled: !_lockBusy,
                        onChanged: _toggleLock,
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

  Future<void> _toggleLock(bool value) async {
    if (_lockBusy) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _lockBusy = true);
    try {
      final AppLockController controller = ref.read(appLockProvider.notifier);
      if (value) {
        final bool ok = await controller.enable(l10n.appLockTitle);
        if (!mounted) return;
        if (ok) {
          AppToast.success(context, l10n.appLockEnabled);
        } else {
          AppToast.error(context, l10n.appLockUnavailable);
        }
      } else {
        await controller.disable();
        if (!mounted) return;
        AppToast.success(context, l10n.appLockDisabled);
      }
    } finally {
      if (mounted) setState(() => _lockBusy = false);
    }
  }

  Future<void> _changeEmail() async {
    final AppLocalizations l10n = context.l10n;
    final AccountAuthState account = ref.read(accountProvider);
    final bool needsPassword =
        account.user?.providerIds.contains('password') ?? true;
    final ({String email, String password})? result = await showDialog<
      ({String email, String password})
    >(
      context: context,
      builder: (BuildContext dialogContext) =>
          _ChangeEmailDialog(needsPassword: needsPassword),
    );
    if (result == null || !mounted) return;
    setState(() => _accountBusy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .changeEmail(
            result.email,
            currentPassword: needsPassword ? result.password : null,
          );
      if (!mounted) return;
      AppToast.success(context, l10n.profileChangeEmailSent);
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _accountBusy = false);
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
    setState(() => _accountBusy = true);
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
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<void> _toggleGoogle(bool linked) async {
    if (_googleBusy) return;
    final AppLocalizations l10n = context.l10n;
    if (!ref.read(firebaseReadyProvider)) {
      AppToast.error(context, l10n.authErrorUnavailable);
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
        linked
            ? l10n.profileUnlinkGoogleSuccess
            : l10n.profileLinkGoogleSuccess,
      );
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == 'cancelled') {
        return;
      } else if (failure.code == 'last_identity') {
        AppToast.error(context, l10n.authErrorLastIdentity);
      } else {
        AppToast.error(context, authErrorMessage(l10n, failure));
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
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == 'reauth_required' &&
          (ref.read(accountProvider).user?.hasPasswordProvider ?? false)) {
        final bool done = await _confirmPasswordAndDelete();
        if (done && mounted) {
          AppToast.success(context, l10n.profileDeleteDone);
          context.go(AppRoutes.settings);
          return;
        }
      } else {
        AppToast.error(context, authErrorMessage(l10n, failure));
      }
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<bool> _confirmPasswordAndDelete() async {
    if (!mounted) return false;
    final AppLocalizations l10n = context.l10n;
    final String? password = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => const _PasswordPromptDialog(),
    );
    if (password == null || !mounted) return false;
    try {
      await ref
          .read(accountProvider.notifier)
          .reauthenticateWithPassword(password);
      await ref.read(accountProvider.notifier).deleteAccount();
      await ref.read(syncControllerProvider.notifier).onAccountDeleted();
      return true;
    } on Object catch (error) {
      if (mounted) {
        AppToast.error(context, authErrorMessage(l10n, error));
      }
      return false;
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

class _ChangeEmailDialog extends StatefulWidget {
  const _ChangeEmailDialog({required this.needsPassword});

  final bool needsPassword;

  @override
  State<_ChangeEmailDialog> createState() => _ChangeEmailDialogState();
}

class _ChangeEmailDialogState extends State<_ChangeEmailDialog> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _valid =>
      isValidEmail(_email.text) &&
      (!widget.needsPassword || _password.text.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return AlertDialog(
      title: Text(
        l10n.profileChangeEmail,
        style: AppTextStyles.title.copyWith(color: scheme.onSurface),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.profileChangeEmailSubtitle,
              style: AppTextStyles.label.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSizes.md),
            AuthTextField(
              controller: _email,
              label: l10n.profileNewEmail,
              prefixIcon: PhosphorIconsRegular.envelopeSimple,
              ltr: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            if (widget.needsPassword)
              AuthPasswordField(
                controller: _password,
                label: l10n.profileCurrentPassword,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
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
                  email: _email.text.trim().toLowerCase(),
                  password: _password.text,
                ))
              : null,
          child: Text(l10n.profileSave),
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
      isValidPassword(_next.text) &&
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
              helperText: _next.text.isNotEmpty && !isValidPassword(_next.text)
                  ? l10n.authPasswordMin
                  : null,
            ),
            PasswordStrengthBar(password: _next.text),
            const SizedBox(height: AppSizes.md),
            AuthPasswordField(
              controller: _confirm,
              label: l10n.authConfirmPassword,
              errorText:
                  _confirm.text.isNotEmpty && _confirm.text != _next.text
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

class _PasswordPromptDialog extends StatefulWidget {
  const _PasswordPromptDialog();

  @override
  State<_PasswordPromptDialog> createState() => _PasswordPromptDialogState();
}

class _PasswordPromptDialogState extends State<_PasswordPromptDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AlertDialog(
      title: Text(
        l10n.profileCurrentPassword,
        style: AppTextStyles.title.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      content: AuthPasswordField(
        controller: _controller,
        label: l10n.profileCurrentPassword,
        onChanged: (_) => setState(() {}),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _controller.text.isEmpty
              ? null
              : () => Navigator.of(context).pop(_controller.text),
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
            decoration: authInputDecoration(context, label: widget.handle),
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
          onPressed: _matches ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.profileDeleteButton),
        ),
      ],
    );
  }
}
