import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_toast.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../data/login_attempt_guard.dart';
import '../domain/auth_repository.dart';
import 'widgets/auth_widgets.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final LoginAttemptGuard _guard = LoginAttemptGuard();

  bool _busy = false;
  bool _googleBusy = false;
  String? _emailError;
  String? _passwordError;
  DateTime? _lockUntil;
  Timer? _lockTimer;

  bool get _locked =>
      _lockUntil != null && _lockUntil!.isAfter(DateTime.now());

  int get _lockSeconds {
    final DateTime? until = _lockUntil;
    if (until == null) return 0;
    final int seconds = until.difference(DateTime.now()).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_restoreLock());
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _restoreLock() async {
    final Duration? remaining = await _guard.remainingLock();
    if (!mounted || remaining == null) return;
    _startLock(remaining);
  }

  void _startLock(Duration duration) {
    _lockTimer?.cancel();
    setState(() => _lockUntil = DateTime.now().add(duration));
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!_locked) {
        timer.cancel();
        setState(() => _lockUntil = null);
        return;
      }
      setState(() {});
    });
  }

  bool _validate() {
    final String email = _email.text.trim();
    final String password = _password.text;
    setState(() {
      _emailError = isValidEmail(email) ? null : context.l10n.authEmailInvalid;
      _passwordError = password.isEmpty ? context.l10n.authPasswordMin : null;
    });
    return _emailError == null && _passwordError == null;
  }

  Future<void> _finishSignIn() async {
    if (!mounted) return;
    if (needsOnboarding(ref)) {
      context.pushReplacement(AppRoutes.onboarding);
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.settings);
    }
  }

  Future<void> _submit() async {
    if (_busy || _googleBusy || _locked) return;
    if (!_validate()) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .signIn(email: _email.text.trim(), password: _password.text);
      await _guard.reset();
      await _finishSignIn();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == 'email_not_confirmed') {
        context.pushReplacement(
          '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(_email.text.trim())}',
        );
        return;
      }
      if (failure.code == 'invalid_credentials') {
        final Duration? lock = await _guard.recordFailure();
        if (!mounted) return;
        if (lock != null) _startLock(lock);
      }
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, failure));
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    if (_busy || _googleBusy || _locked) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _googleBusy = true);
    try {
      await ref.read(accountProvider.notifier).signInWithGoogle();
      await _guard.reset();
      await _finishSignIn();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == 'cancelled') {
        AppToast.info(context, l10n.authErrorCancelled);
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

  void _continueAsGuest() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.settings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final bool locked = _locked;
    final bool disabled = _busy || _googleBusy || locked;

    return AuthScaffold(
      icon: PhosphorIconsRegular.lockKey,
      title: l10n.authLoginTitle,
      subtitle: l10n.authLoginSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _email,
            enabled: !_busy && !_googleBusy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const <String>[AutofillHints.email],
            style: AppTextStyles.body,
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
            decoration: authInputDecoration(
              context,
              label: l10n.authEmail,
              prefixIcon: const Icon(PhosphorIconsRegular.envelopeSimple, size: 19),
              errorText: _emailError,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          AuthPasswordField(
            controller: _password,
            label: l10n.authPassword,
            errorText: _passwordError,
            enabled: !_busy && !_googleBusy,
            autofillHints: const <String>[AutofillHints.password],
            onSubmitted: (_) => _submit(),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSizes.xs),
              child: TextButton(
                onPressed: disabled
                    ? null
                    : () => context.push(
                        AppRoutes.forgotPassword,
                        extra: _email.text.trim(),
                      ),
                style: TextButton.styleFrom(
                  foregroundColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.sm,
                    vertical: AppSizes.xs,
                  ),
                ),
                child: Text(
                  l10n.authForgotPassword,
                  style: AppTextStyles.label.copyWith(color: scheme.primary),
                ),
              ),
            ),
          ),
          if (locked) ...<Widget>[
            const SizedBox(height: AppSizes.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.md,
                vertical: AppSizes.sm,
              ),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                border: Border.all(color: scheme.error.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: <Widget>[
                  Icon(PhosphorIconsRegular.warning, size: 18, color: scheme.error),
                  const SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Text(
                      l10n.authLockedCountdown('$_lockSeconds'),
                      style: AppTextStyles.label.copyWith(color: scheme.error),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSizes.lg),
          AuthButton(
            label: l10n.authSignIn,
            onPressed: locked ? null : _submit,
            loading: _busy,
          ),
          if (SupabaseConfig.googleEnabled) ...<Widget>[
            const SizedBox(height: AppSizes.lg),
            const OrDivider(),
            const SizedBox(height: AppSizes.lg),
            GoogleAuthButton(
              onPressed: locked ? null : _google,
              loading: _googleBusy,
            ),
          ],
          const SizedBox(height: AppSizes.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: Text(
                  l10n.authNoAccount,
                  style: AppTextStyles.body.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                onPressed: disabled
                    ? null
                    : () => context.push(AppRoutes.register),
                style: TextButton.styleFrom(
                  foregroundColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
                ),
                child: Text(
                  l10n.authSignUp,
                  style: AppTextStyles.label.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          TextButton(
            onPressed: disabled ? null : _continueAsGuest,
            style: TextButton.styleFrom(
              foregroundColor: scheme.onSurfaceVariant,
            ),
            child: Text(
              l10n.authContinueGuest,
              style: AppTextStyles.label.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool isValidEmail(String value) {
  final String email = value.trim();
  if (email.isEmpty || email.length > 254) return false;
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
}
