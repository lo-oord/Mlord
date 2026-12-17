import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/app_toast.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import 'widgets/auth_widgets.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(_onChanged);
    _confirm.addListener(_onChanged);
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  bool get _passwordOk => _password.text.length >= 8;
  bool get _confirmOk =>
      _confirm.text.isNotEmpty && _confirm.text == _password.text;

  Future<void> _submit() async {
    if (_busy || !_passwordOk || !_confirmOk) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .updatePassword(_password.text);
      if (!mounted) return;
      AppToast.success(context, l10n.authPasswordUpdated);
      context.go(
        needsOnboarding(ref) ? AppRoutes.onboarding : AppRoutes.settings,
      );
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AuthScaffold(
      icon: PhosphorIconsRegular.lockKey,
      title: l10n.authResetPasswordTitle,
      subtitle: l10n.authResetPasswordSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AuthPasswordField(
            controller: _password,
            label: l10n.profileNewPassword,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.newPassword],
            helperText: _password.text.isNotEmpty && !_passwordOk
                ? l10n.authPasswordMin
                : null,
          ),
          PasswordStrengthBar(password: _password.text),
          const SizedBox(height: AppSizes.md),
          AuthPasswordField(
            controller: _confirm,
            label: l10n.authConfirmPassword,
            enabled: !_busy,
            autofillHints: const <String>[AutofillHints.newPassword],
            onSubmitted: (_) => _submit(),
            errorText: _confirm.text.isNotEmpty && !_confirmOk
                ? l10n.authPasswordMismatch
                : null,
          ),
          const SizedBox(height: AppSizes.xl),
          AuthButton(
            label: l10n.authSavePassword,
            onPressed: _passwordOk && _confirmOk ? _submit : null,
            loading: _busy,
          ),
        ],
      ),
    );
  }
}
