import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/utils/app_haptics.dart';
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
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();
  bool _touchedPassword = false;
  bool _touchedConfirm = false;
  int _passwordShake = 0;
  int _confirmShake = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(_onChanged);
    _confirm.addListener(_onChanged);
    _passwordFocus.addListener(_onPasswordFocus);
    _confirmFocus.addListener(_onConfirmFocus);
  }

  @override
  void dispose() {
    _password.removeListener(_onChanged);
    _confirm.removeListener(_onChanged);
    _passwordFocus.removeListener(_onPasswordFocus);
    _confirmFocus.removeListener(_onConfirmFocus);
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _onPasswordFocus() {
    if (!_passwordFocus.hasFocus && !_touchedPassword && mounted) {
      _touchedPassword = true;
      setState(() {});
    }
  }

  void _onConfirmFocus() {
    if (!_confirmFocus.hasFocus && !_touchedConfirm && mounted) {
      _touchedConfirm = true;
      setState(() {});
    }
  }

  bool get _passwordOk => _password.text.length >= 8;
  bool get _confirmOk =>
      _confirm.text.isNotEmpty && _confirm.text == _password.text;

  Future<void> _submit() async {
    if (_busy) return;
    _touchedPassword = true;
    _touchedConfirm = true;
    if (!_passwordOk || !_confirmOk) {
      setState(() {
        if (!_passwordOk) _passwordShake++;
        if (!_confirmOk) _confirmShake++;
      });
      unawaited(AppHaptics.error());
      if (!_passwordOk) {
        _passwordFocus.requestFocus();
      } else {
        _confirmFocus.requestFocus();
      }
      return;
    }
    FocusScope.of(context).unfocus();
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .updatePassword(_password.text);
      if (!mounted) return;
      unawaited(AppHaptics.success());
      AppToast.success(context, l10n.authPasswordUpdated);
      context.go(
        needsOnboarding(ref) ? AppRoutes.onboarding : AppRoutes.settings,
      );
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(AppHaptics.error());
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final bool passwordError = _touchedPassword && !_passwordOk;
    final bool confirmError = _touchedConfirm && !_confirmOk;
    final bool matched = _confirm.text.isNotEmpty && _confirmOk;

    return AuthScaffold(
      icon: PhosphorIconsRegular.lockKey,
      title: l10n.authResetPasswordTitle,
      child: FocusTraversalGroup(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AuthPasswordField(
                controller: _password,
                label: l10n.profileNewPassword,
                enabled: !_busy,
                focusNode: _passwordFocus,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.newPassword],
                errorText: passwordError ? l10n.authPasswordMin : null,
                shakeCount: _passwordShake,
                onSubmitted: (_) => _confirmFocus.requestFocus(),
              ),
              PasswordStrengthBar(password: _password.text),
              const SizedBox(height: AppSizes.sm),
              AuthPasswordField(
                controller: _confirm,
                label: l10n.authConfirmPassword,
                enabled: !_busy,
                focusNode: _confirmFocus,
                autofillHints: const <String>[AutofillHints.newPassword],
                errorText: confirmError ? l10n.authPasswordMismatch : null,
                statusText: matched && !confirmError
                    ? l10n.authPasswordMatch
                    : null,
                statusColor: semantic.success,
                statusIcon: matched && !confirmError
                    ? PhosphorIconsRegular.checkCircle
                    : null,
                accentColor: matched && !confirmError ? semantic.success : null,
                shakeCount: _confirmShake,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSizes.xl),
              AuthButton(
                label: l10n.authSavePassword,
                onPressed: _passwordOk && _confirmOk ? _submit : null,
                loading: _busy,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
