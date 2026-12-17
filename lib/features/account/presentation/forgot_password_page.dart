import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_toast.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../application/auth_validators.dart';
import 'widgets/auth_widgets.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({this.initialEmail = '', super.key});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail,
  );
  final FocusNode _emailFocus = FocusNode();
  String? _error;
  bool _touched = false;
  int _shake = 0;
  bool _busy = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _emailFocus.removeListener(_onFocus);
    _emailFocus.dispose();
    _email.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_emailFocus.hasFocus || !mounted || _touched) return;
    _touched = true;
    final String email = _email.text.trim();
    if (email.isNotEmpty && !isValidEmail(email)) {
      setState(() => _error = context.l10n.authEmailInvalid);
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    final AppLocalizations l10n = context.l10n;
    final String email = _email.text.trim().toLowerCase();
    _touched = true;
    if (!isValidEmail(email)) {
      setState(() {
        _error = l10n.authEmailInvalid;
        _shake++;
      });
      unawaited(AppHaptics.error());
      _emailFocus.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await ref.read(accountProvider.notifier).resetPassword(email);
      if (!mounted) return;
      unawaited(AppHaptics.success());
      setState(() => _sent = true);
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(AppHaptics.error());
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _backToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final AppLocalizations l10n = context.l10n;

    final Widget form = FocusTraversalGroup(
      key: const ValueKey<String>('form'),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthTextField(
              controller: _email,
              label: l10n.authEmail,
              prefixIcon: PhosphorIconsRegular.envelopeSimple,
              enabled: !_busy,
              focusNode: _emailFocus,
              ltr: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.email],
              errorText: _error,
              shakeCount: _shake,
              onChanged: (String value) {
                if (_error != null && isValidEmail(value.trim())) {
                  setState(() => _error = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSizes.sm),
            AuthButton(
              label: l10n.authSendLink,
              onPressed: _submit,
              loading: _busy,
            ),
          ],
        ),
      ),
    );

    final Widget success = Column(
      key: const ValueKey<String>('success'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: semantic.successContainer,
              shape: BoxShape.circle,
              border: Border.all(
                color: semantic.success.withValues(alpha: 0.5),
              ),
            ),
            child: Icon(
              PhosphorIconsRegular.checkCircle,
              size: 42,
              color: semantic.success,
            ),
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        Text(
          l10n.authResetSent,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: AppSizes.xl),
        AuthButton(
          label: l10n.authSignIn,
          onPressed: _backToLogin,
        ),
      ],
    );

    return AuthScaffold(
      icon: _sent ? null : PhosphorIconsRegular.key,
      title: l10n.authForgotTitle,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: _sent ? success : form,
      ),
    );
  }
}
