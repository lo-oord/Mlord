import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_toast.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../application/auth_validators.dart';
import '../data/login_attempt_guard.dart';
import '../domain/account_auth_state.dart';
import '../domain/auth_repository.dart';
import 'widgets/auth_widgets.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  static const String _lastEmailKey = 'mlord.auth.lastEmail';

  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final LoginAttemptGuard _guard = LoginAttemptGuard();

  bool _busy = false;
  bool _googleBusy = false;
  String? _emailError;
  String? _passwordError;
  String? _emailSuggestion;
  int _emailShake = 0;
  int _passwordShake = 0;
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
    final SharedPreferences prefs = ref.read(sharedPreferencesProvider);
    final String saved = prefs.getString(_lastEmailKey) ?? '';
    if (saved.isNotEmpty) _email.text = saved;
    _emailFocus.addListener(_onEmailFocus);
    _passwordFocus.addListener(_onPasswordFocus);
    unawaited(_restoreLock());
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _emailFocus.removeListener(_onEmailFocus);
    _passwordFocus.removeListener(_onPasswordFocus);
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _onEmailFocus() {
    if (_emailFocus.hasFocus || !mounted) return;
    final String email = _email.text.trim();
    if (email.isNotEmpty && !isValidEmail(email)) {
      setState(() => _emailError = context.l10n.authEmailInvalid);
    }
  }

  void _onPasswordFocus() {
    if (_passwordFocus.hasFocus || !mounted) return;
    if (_password.text.isNotEmpty && _password.text.length < 8) {
      setState(() => _passwordError = context.l10n.authPasswordMin);
    }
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
    final AppLocalizations l10n = context.l10n;
    final String email = _email.text.trim();
    final String password = _password.text;
    final String? emailError = isValidEmail(email)
        ? null
        : l10n.authEmailInvalid;
    final String? passwordError = password.isEmpty
        ? l10n.authPasswordMin
        : (password.length < 8 ? l10n.authPasswordMin : null);
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
      if (emailError != null) _emailShake++;
      if (passwordError != null) _passwordShake++;
    });
    if (emailError != null) {
      unawaited(AppHaptics.error());
      _emailFocus.requestFocus();
      return false;
    }
    if (passwordError != null) {
      unawaited(AppHaptics.error());
      _passwordFocus.requestFocus();
      return false;
    }
    return true;
  }

  Future<void> _saveLastEmail() async {
    final String? email = ref.read(accountProvider).email;
    if (email == null || email.isEmpty) return;
    try {
      await ref.read(sharedPreferencesProvider).setString(_lastEmailKey, email);
    } on Object {
      // Remembering the email is optional.
    }
  }

  Future<void> _finishSignIn() async {
    if (!mounted) return;
    unawaited(AppHaptics.success());
    await _saveLastEmail();
    if (!mounted) return;
    final AccountAuthState account = ref.read(accountProvider);
    if (account.status == AccountStatus.unverified) {
      final String email = account.email ?? _email.text.trim();
      context.pushReplacement(
        '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(email)}',
      );
      return;
    }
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
    FocusScope.of(context).unfocus();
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
      unawaited(AppHaptics.error());
      AppToast.error(context, authErrorMessage(l10n, failure));
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(AppHaptics.error());
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    if (_busy || _googleBusy || _locked) return;
    final AppLocalizations l10n = context.l10n;
    FocusScope.of(context).unfocus();
    setState(() => _googleBusy = true);
    try {
      await ref.read(accountProvider.notifier).signInWithGoogle();
      await _guard.reset();
      await _finishSignIn();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      // Cancelling the Google window is not an error.
      if (failure.code == 'cancelled') return;
      unawaited(AppHaptics.error());
      AppToast.error(context, authErrorMessage(l10n, failure));
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(AppHaptics.error());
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
    final bool fieldsEnabled = !_busy && !_googleBusy;
    final bool disabled = _busy || _googleBusy || locked;
    final bool showSuggestion =
        _emailError == null && _emailSuggestion != null;

    return AuthScaffold(
      showLogo: true,
      title: l10n.authLoginTitle,
      child: FocusTraversalGroup(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AuthTextField(
                controller: _email,
                label: l10n.authEmail,
                prefixIcon: PhosphorIconsRegular.envelopeSimple,
                enabled: fieldsEnabled,
                focusNode: _emailFocus,
                ltr: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                shakeCount: _emailShake,
                errorText: _emailError,
                statusText: showSuggestion
                    ? l10n.authEmailSuggestion(_emailSuggestion!)
                    : null,
                statusColor: scheme.onSurfaceVariant,
                onStatusTap: showSuggestion
                    ? () {
                        _email.text = _emailSuggestion!;
                        setState(() {
                          _emailSuggestion = null;
                          _emailError = null;
                        });
                      }
                    : null,
                onChanged: (String value) {
                  final String trimmed = value.trim();
                  final String? suggestion = isValidEmail(trimmed)
                      ? suggestEmail(trimmed)
                      : null;
                  final bool clearError =
                      _emailError != null && isValidEmail(trimmed);
                  if (clearError || suggestion != _emailSuggestion) {
                    setState(() {
                      if (clearError) _emailError = null;
                      _emailSuggestion = suggestion;
                    });
                  }
                },
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: AppSizes.xs),
              AuthPasswordField(
                controller: _password,
                label: l10n.authPassword,
                enabled: fieldsEnabled,
                focusNode: _passwordFocus,
                autofillHints: const <String>[AutofillHints.password],
                textInputAction: TextInputAction.done,
                errorText: _passwordError,
                shakeCount: _passwordShake,
                onChanged: (_) {
                  if (_passwordError != null) {
                    setState(() => _passwordError = null);
                  }
                },
                onSubmitted: (_) => _submit(),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: disabled
                      ? null
                      : () => context.push(
                          AppRoutes.forgotPassword,
                          extra: _email.text.trim(),
                        ),
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.primary,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.sm,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    l10n.authForgotPassword,
                    style: AppTextStyles.label.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: locked
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.sm),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              PhosphorIconsRegular.warning,
                              size: 15,
                              color: scheme.error,
                            ),
                            const SizedBox(width: AppSizes.xs),
                            Flexible(
                              child: Text(
                                l10n.authLockedCountdown('$_lockSeconds'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.label.copyWith(
                                  fontSize: 12,
                                  color: scheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: AppSizes.sm),
              AuthButton(
                label: l10n.authSignIn,
                onPressed: locked ? null : _submit,
                loading: _busy,
              ),
              const SizedBox(height: AppSizes.xl),
              const OrDivider(),
              const SizedBox(height: AppSizes.xl),
              GoogleAuthButton(
                onPressed: locked || _busy ? null : _google,
                loading: _googleBusy,
              ),
              const SizedBox(height: AppSizes.lg),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    l10n.authNoAccount,
                    style: AppTextStyles.body.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed: disabled
                        ? null
                        : () => context.push(AppRoutes.register),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.primary,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
              const SizedBox(height: AppSizes.xs),
              TextButton(
                onPressed: disabled ? null : _continueAsGuest,
                style: TextButton.styleFrom(
                  foregroundColor: scheme.onSurfaceVariant,
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
        ),
      ),
    );
  }
}
