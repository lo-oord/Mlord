import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_toast.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../domain/auth_repository.dart';
import 'login_page.dart' show isValidEmail;
import 'widgets/auth_widgets.dart';
import 'widgets/username_field.dart';

class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final TextEditingController _displayName = TextEditingController();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  UsernameCheckState _usernameState = UsernameCheckState.idle;
  bool _terms = false;
  bool _age = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final TextEditingController controller in <TextEditingController>[
      _displayName,
      _username,
      _email,
      _password,
      _confirm,
    ]) {
      controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    _displayName.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  bool get _displayNameOk {
    final String name = _displayName.text.trim();
    return name.isNotEmpty && name.length <= 40;
  }

  bool get _emailOk => isValidEmail(_email.text);

  bool get _passwordOk => _password.text.length >= 8;

  bool get _confirmOk =>
      _confirm.text.isNotEmpty && _confirm.text == _password.text;

  bool get _canSubmit =>
      !_busy &&
      _displayNameOk &&
      _usernameState == UsernameCheckState.available &&
      _emailOk &&
      _passwordOk &&
      _confirmOk &&
      _terms &&
      _age;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final AppLocalizations l10n = context.l10n;
    final String email = _email.text.trim().toLowerCase();
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .signUp(
            email: email,
            password: _password.text,
            username: _username.text.trim().toLowerCase(),
            displayName: _displayName.text.trim(),
          );
      if (!mounted) return;
      context.pushReplacement(
        '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(email)}',
      );
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(
        context,
        authErrorMessage(
          l10n,
          error is AuthFailure ? error : const AuthFailure('unknown'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AuthScaffold(
      icon: PhosphorIconsRegular.userPlus,
      title: l10n.authSignUpTitle,
      subtitle: l10n.authSignUpSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _displayName,
            enabled: !_busy,
            maxLength: 40,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            style: AppTextStyles.body,
            decoration: authInputDecoration(
              context,
              label: l10n.authDisplayName,
              prefixIcon: const Icon(PhosphorIconsRegular.smiley, size: 19),
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSizes.md),
          UsernameField(
            controller: _username,
            enabled: !_busy,
            onStateChanged: (UsernameCheckState state) {
              if (mounted) setState(() => _usernameState = state);
            },
          ),
          const SizedBox(height: AppSizes.md),
          TextField(
            controller: _email,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const <String>[AutofillHints.email],
            style: AppTextStyles.body,
            decoration: authInputDecoration(
              context,
              label: l10n.authEmail,
              prefixIcon: const Icon(PhosphorIconsRegular.envelopeSimple, size: 19),
              errorText: _email.text.isNotEmpty && !_emailOk
                  ? l10n.authEmailInvalid
                  : null,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          AuthPasswordField(
            controller: _password,
            label: l10n.authPassword,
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
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            errorText: _confirm.text.isNotEmpty && !_confirmOk
                ? l10n.authPasswordMismatch
                : null,
          ),
          const SizedBox(height: AppSizes.lg),
          _CheckRow(
            value: _terms,
            enabled: !_busy,
            onChanged: (bool value) => setState(() => _terms = value),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  l10n.authTermsPrefix,
                  style: AppTextStyles.body.copyWith(color: scheme.onSurface),
                ),
                _LinkText(
                  text: l10n.aboutTerms,
                  onTap: () => context.push(AppRoutes.terms),
                ),
                Text(
                  ' • ',
                  style: AppTextStyles.body.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                _LinkText(
                  text: l10n.aboutPrivacy,
                  onTap: () => context.push(AppRoutes.privacy),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          _CheckRow(
            value: _age,
            enabled: !_busy,
            onChanged: (bool value) => setState(() => _age = value),
            child: Text(
              l10n.authAgeConfirm,
              style: AppTextStyles.body.copyWith(color: scheme.onSurface),
            ),
          ),
          const SizedBox(height: AppSizes.xl),
          AuthButton(
            label: l10n.authSignUp,
            onPressed: _canSubmit ? _submit : null,
            loading: _busy,
          ),
          const SizedBox(height: AppSizes.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: Text(
                  l10n.authHaveAccount,
                  style: AppTextStyles.body.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
                style: TextButton.styleFrom(
                  foregroundColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
                ),
                child: Text(
                  l10n.authSignIn,
                  style: AppTextStyles.label.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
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

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.value,
    required this.onChanged,
    required this.child,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 28,
          height: 28,
          child: Checkbox(
            value: value,
            onChanged: enabled
                ? (bool? next) => onChanged(next ?? false)
                : null,
            activeColor: scheme.primary,
            checkColor: scheme.onPrimary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        ),
        const SizedBox(width: AppSizes.sm),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: child)),
      ],
    );
  }
}

class _LinkText extends StatelessWidget {
  const _LinkText({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.xs),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Text(
          text,
          style: AppTextStyles.body.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: scheme.primary,
          ),
        ),
      ),
    );
  }
}
