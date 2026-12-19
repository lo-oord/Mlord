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
import '../application/birth_date.dart';
import '../application/password_rules.dart';
import '../application/username_rules.dart';
import '../domain/auth_repository.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/birth_date_field.dart';
import 'widgets/country_field.dart';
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

  final FocusNode _displayNameFocus = FocusNode();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  final ValueNotifier<UsernameCheckState> _usernameState =
      ValueNotifier<UsernameCheckState>(UsernameCheckState.idle);
  final ValueNotifier<bool> _nameValid = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _busy = ValueNotifier<bool>(false);

  DateTime? _birthDate;
  DateTime? _birthDateError;
  String? _country;
  String? _gender;

  int _step = 0;
  bool _forward = true;

  @override
  void dispose() {
    _displayName.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _displayNameFocus.dispose();
    _usernameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _usernameState.dispose();
    _nameValid.dispose();
    _busy.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    if (step == _step) return;
    FocusScope.of(context).unfocus();
    unawaited(AppHaptics.tap());
    setState(() {
      _forward = step > _step;
      _step = step;
    });
  }

  void _handleBack() {
    if (_step > 0) {
      _goTo(_step - 1);
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _onIdentityChanged(UsernameCheckState state, bool nameValid) {
    _usernameState.value = state;
    _nameValid.value = nameValid;
  }

  void _setBirthDate(DateTime date) {
    setState(() {
      _birthDate = date;
      _birthDateError = canRegisterWithBirthDate(date) ? null : date;
    });
  }

  String? _birthDateErrorText(AppLocalizations l10n) {
    if (_birthDateError == null) return null;
    if (!isAtLeastAge(_birthDateError!, minimumAccountAge)) {
      return l10n.authBirthDateUnderage;
    }
    return l10n.authBirthDateInvalid;
  }

  Future<void> _submit() async {
    if (_busy.value) return;
    final AppLocalizations l10n = context.l10n;
    if (_usernameState.value != UsernameCheckState.available ||
        !_nameValid.value) {
      _goTo(1);
      return;
    }
    final DateTime? birthDate = _birthDate;
    if (birthDate == null || !canRegisterWithBirthDate(birthDate)) {
      _goTo(2);
      return;
    }
    FocusScope.of(context).unfocus();
    _busy.value = true;
    final String email = _email.text.trim().toLowerCase();
    try {
      await ref
          .read(accountProvider.notifier)
          .signUp(
            email: email,
            password: _password.text,
            username: sanitizeUsername(_username.text),
            displayName: _displayName.text.trim(),
            birthDate: birthDate,
            country: _country,
            gender: _gender,
            termsAccepted: true,
          );
      if (!mounted) return;
      unawaited(AppHaptics.success());
      context.pushReplacement(
        '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(email)}',
      );
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(AppHaptics.error());
      final AuthFailure failure = error is AuthFailure
          ? error
          : const AuthFailure('unknown');
      AppToast.error(context, authErrorMessage(l10n, failure));
      if (failure.code == 'username_taken') {
        _usernameState.value = UsernameCheckState.idle;
        _goTo(1);
      }
    } finally {
      if (mounted) _busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Duration duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _handleBack();
      },
      child: AuthScaffold(
        showLogo: true,
        title: l10n.authSignUpTitle,
        onBack: _handleBack,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _StepIndicator(step: _step, count: 4, animate: !reduceMotion),
            const SizedBox(height: AppSizes.xl),
            AnimatedSwitcher(
              duration: duration,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (Widget child, Animation<double> animation) {
                final Animation<Offset> offset = Tween<Offset>(
                  begin: Offset(_forward ? 0.05 : -0.05, 0),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: offset, child: child),
                );
              },
              child: switch (_step) {
                0 => _AccountStep(
                  key: const ValueKey<int>(0),
                  email: _email,
                  password: _password,
                  confirm: _confirm,
                  emailFocus: _emailFocus,
                  passwordFocus: _passwordFocus,
                  confirmFocus: _confirmFocus,
                  onNext: () => _goTo(1),
                ),
                1 => _IdentityStep(
                  key: const ValueKey<int>(1),
                  username: _username,
                  displayName: _displayName,
                  usernameFocus: _usernameFocus,
                  displayNameFocus: _displayNameFocus,
                  usernameState: _usernameState,
                  onChanged: _onIdentityChanged,
                  onNext: () => _goTo(2),
                ),
                2 => _PersonalStep(
                  key: const ValueKey<int>(2),
                  birthDate: _birthDate,
                  birthDateError: _birthDateErrorText(l10n),
                  country: _country,
                  gender: _gender,
                  onBirthDate: _setBirthDate,
                  onCountry: (String? code) =>
                      setState(() => _country = code),
                  onGender: (String? gender) =>
                      setState(() => _gender = gender),
                  onNext: () => _goTo(3),
                ),
                _ => _ConsentStep(
                  key: const ValueKey<int>(3),
                  usernameState: _usernameState,
                  nameValid: _nameValid,
                  birthDate: _birthDate,
                  busy: _busy,
                  onSubmit: _submit,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({
    required this.step,
    required this.count,
    required this.animate,
  });

  final int step;
  final int count;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        for (int i = 0; i < count; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: AppSizes.sm),
          Expanded(
            child: AnimatedContainer(
              duration: animate
                  ? const Duration(milliseconds: 200)
                  : Duration.zero,
              height: 3,
              decoration: BoxDecoration(
                color: i <= step
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmailState {
  const _EmailState({this.error, this.suggestion, this.shake = 0});

  final String? error;
  final String? suggestion;
  final int shake;
}

class _ErrorState {
  const _ErrorState({this.error, this.shake = 0});

  final String? error;
  final int shake;
}

class _AccountStep extends StatefulWidget {
  const _AccountStep({
    required this.email,
    required this.password,
    required this.confirm,
    required this.emailFocus,
    required this.passwordFocus,
    required this.confirmFocus,
    required this.onNext,
    super.key,
  });

  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController confirm;
  final FocusNode emailFocus;
  final FocusNode passwordFocus;
  final FocusNode confirmFocus;
  final VoidCallback onNext;

  @override
  State<_AccountStep> createState() => _AccountStepState();
}

class _AccountStepState extends State<_AccountStep> {
  final ValueNotifier<_EmailState> _emailState = ValueNotifier<_EmailState>(
    const _EmailState(),
  );
  final ValueNotifier<_ErrorState> _passwordError = ValueNotifier<_ErrorState>(
    const _ErrorState(),
  );
  final ValueNotifier<_ErrorState> _confirmError = ValueNotifier<_ErrorState>(
    const _ErrorState(),
  );
  final ValueNotifier<bool> _canContinue = ValueNotifier<bool>(false);

  bool _touchedEmail = false;
  bool _touchedPassword = false;
  bool _touchedConfirm = false;

  @override
  void initState() {
    super.initState();
    widget.email.addListener(_onChanged);
    widget.password.addListener(_onChanged);
    widget.confirm.addListener(_onChanged);
    widget.emailFocus.addListener(_onEmailFocus);
    widget.passwordFocus.addListener(_onPasswordFocus);
    widget.confirmFocus.addListener(_onConfirmFocus);
  }

  @override
  void dispose() {
    widget.email.removeListener(_onChanged);
    widget.password.removeListener(_onChanged);
    widget.confirm.removeListener(_onChanged);
    widget.emailFocus.removeListener(_onEmailFocus);
    widget.passwordFocus.removeListener(_onPasswordFocus);
    widget.confirmFocus.removeListener(_onConfirmFocus);
    _emailState.dispose();
    _passwordError.dispose();
    _confirmError.dispose();
    _canContinue.dispose();
    super.dispose();
  }

  bool get _emailValid => isValidEmail(widget.email.text);
  bool get _passwordValid => isValidPassword(widget.password.text);

  void _onEmailFocus() {
    if (!widget.emailFocus.hasFocus && !_touchedEmail && mounted) {
      _touchedEmail = true;
      _refresh();
    }
  }

  void _onPasswordFocus() {
    if (!widget.passwordFocus.hasFocus && !_touchedPassword && mounted) {
      _touchedPassword = true;
      _refresh();
    }
  }

  void _onConfirmFocus() {
    if (!widget.confirmFocus.hasFocus && !_touchedConfirm && mounted) {
      _touchedConfirm = true;
      _refresh();
    }
  }

  void _onChanged() {
    if (mounted) _refresh();
  }

  bool _refresh({bool shakeInvalid = false}) {
    final AppLocalizations l10n = context.l10n;
    final String email = widget.email.text.trim();
    final String password = widget.password.text;
    final String confirm = widget.confirm.text;

    final bool emailValid = isValidEmail(email);
    final bool passwordValid = isValidPassword(password);
    final bool confirmValid = confirm.isNotEmpty && confirm == password;

    final String? emailError = _touchedEmail && !emailValid
        ? l10n.authEmailInvalid
        : null;
    final String? suggestion = emailValid ? suggestEmail(email) : null;

    final _EmailState oldEmail = _emailState.value;
    final int emailShake = shakeInvalid && !emailValid
        ? oldEmail.shake + 1
        : oldEmail.shake;
    if (oldEmail.error != emailError ||
        oldEmail.suggestion != suggestion ||
        oldEmail.shake != emailShake) {
      _emailState.value = _EmailState(
        error: emailError,
        suggestion: suggestion,
        shake: emailShake,
      );
    }

    final String? passwordError = _touchedPassword && !passwordValid
        ? l10n.authPasswordMin
        : null;
    final _ErrorState oldPassword = _passwordError.value;
    final int passwordShake = shakeInvalid && !passwordValid
        ? oldPassword.shake + 1
        : oldPassword.shake;
    if (oldPassword.error != passwordError ||
        oldPassword.shake != passwordShake) {
      _passwordError.value = _ErrorState(
        error: passwordError,
        shake: passwordShake,
      );
    }

    final String? confirmError = _touchedConfirm && !confirmValid
        ? l10n.authPasswordMismatch
        : null;
    final _ErrorState oldConfirm = _confirmError.value;
    final int confirmShake = shakeInvalid && !confirmValid
        ? oldConfirm.shake + 1
        : oldConfirm.shake;
    if (oldConfirm.error != confirmError ||
        oldConfirm.shake != confirmShake) {
      _confirmError.value = _ErrorState(
        error: confirmError,
        shake: confirmShake,
      );
    }

    final bool can = emailValid && passwordValid && confirmValid;
    if (_canContinue.value != can) _canContinue.value = can;
    return can;
  }

  void _next() {
    _touchedEmail = true;
    _touchedPassword = true;
    _touchedConfirm = true;
    final bool ok = _refresh(shakeInvalid: true);
    if (!ok) {
      unawaited(AppHaptics.error());
      if (!_emailValid) {
        widget.emailFocus.requestFocus();
      } else if (!_passwordValid) {
        widget.passwordFocus.requestFocus();
      } else {
        widget.confirmFocus.requestFocus();
      }
      return;
    }
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final AppLocalizations l10n = context.l10n;

    return FocusTraversalGroup(
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ValueListenableBuilder<_EmailState>(
              valueListenable: _emailState,
              builder: (BuildContext context, _EmailState state, Widget? _) {
                return AuthTextField(
                  controller: widget.email,
                  label: l10n.authEmail,
                  prefixIcon: PhosphorIconsRegular.envelopeSimple,
                  focusNode: widget.emailFocus,
                  ltr: true,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.email],
                  shakeCount: state.shake,
                  errorText: state.error,
                  statusText: state.error == null && state.suggestion != null
                      ? l10n.authEmailSuggestion(state.suggestion!)
                      : null,
                  statusColor: scheme.onSurfaceVariant,
                  onStatusTap: state.error == null && state.suggestion != null
                      ? () {
                          widget.email.text = state.suggestion!;
                        }
                      : null,
                  onSubmitted: (_) => widget.passwordFocus.requestFocus(),
                );
              },
            ),
            ValueListenableBuilder<_ErrorState>(
              valueListenable: _passwordError,
              builder: (BuildContext context, _ErrorState state, Widget? _) {
                return AuthPasswordField(
                  controller: widget.password,
                  label: l10n.authPassword,
                  focusNode: widget.passwordFocus,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  errorText: state.error,
                  shakeCount: state.shake,
                  onSubmitted: (_) => widget.confirmFocus.requestFocus(),
                );
              },
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.password,
              builder: (
                BuildContext context,
                TextEditingValue value,
                Widget? _,
              ) {
                return PasswordStrengthBar(password: value.text);
              },
            ),
            const SizedBox(height: AppSizes.xs),
            AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[
                widget.password,
                widget.confirm,
                _confirmError,
              ]),
              builder: (BuildContext context, Widget? _) {
                final _ErrorState state = _confirmError.value;
                final bool matched =
                    widget.confirm.text.isNotEmpty &&
                    widget.confirm.text == widget.password.text;
                return AuthPasswordField(
                  controller: widget.confirm,
                  label: l10n.authConfirmPassword,
                  focusNode: widget.confirmFocus,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  errorText: state.error,
                  statusText: matched && state.error == null
                      ? l10n.authPasswordMatch
                      : null,
                  statusColor: semantic.success,
                  statusIcon: matched && state.error == null
                      ? PhosphorIconsRegular.checkCircle
                      : null,
                  accentColor: matched && state.error == null
                      ? semantic.success
                      : null,
                  shakeCount: state.shake,
                  onSubmitted: (_) => _next(),
                );
              },
            ),
            const SizedBox(height: AppSizes.lg),
            ValueListenableBuilder<bool>(
              valueListenable: _canContinue,
              builder: (BuildContext context, bool can, Widget? _) {
                return AuthButton(
                  label: l10n.authNext,
                  onPressed: can ? _next : null,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityStep extends StatefulWidget {
  const _IdentityStep({
    required this.username,
    required this.displayName,
    required this.usernameFocus,
    required this.displayNameFocus,
    required this.usernameState,
    required this.onChanged,
    required this.onNext,
    super.key,
  });

  final TextEditingController username;
  final TextEditingController displayName;
  final FocusNode usernameFocus;
  final FocusNode displayNameFocus;
  final ValueNotifier<UsernameCheckState> usernameState;
  final void Function(UsernameCheckState state, bool nameValid) onChanged;
  final VoidCallback onNext;

  @override
  State<_IdentityStep> createState() => _IdentityStepState();
}

class _IdentityStepState extends State<_IdentityStep> {
  final ValueNotifier<_ErrorState> _nameError = ValueNotifier<_ErrorState>(
    const _ErrorState(),
  );
  final ValueNotifier<bool> _canContinue = ValueNotifier<bool>(false);
  UsernameCheckState _username = UsernameCheckState.idle;
  bool _touchedName = false;
  int _usernameShake = 0;

  @override
  void initState() {
    super.initState();
    widget.displayName.addListener(_onNameChanged);
    widget.displayNameFocus.addListener(_onNameFocus);
    _username = widget.usernameState.value;
    _updateCanContinue();
  }

  @override
  void dispose() {
    widget.displayName.removeListener(_onNameChanged);
    widget.displayNameFocus.removeListener(_onNameFocus);
    _nameError.dispose();
    _canContinue.dispose();
    super.dispose();
  }

  bool get _nameValid {
    final String name = widget.displayName.text.trim();
    return name.length >= 2 && name.length <= 30;
  }

  void _onNameFocus() {
    if (!widget.displayNameFocus.hasFocus && !_touchedName && mounted) {
      _touchedName = true;
      _refreshName(shakeInvalid: false);
    }
  }

  void _onNameChanged() {
    if (!mounted) return;
    _refreshName(shakeInvalid: false);
    widget.onChanged(_username, _nameValid);
  }

  void _refreshName({required bool shakeInvalid}) {
    final AppLocalizations l10n = context.l10n;
    final String name = widget.displayName.text.trim();
    String? error;
    if (_touchedName) {
      if (name.isEmpty) {
        error = l10n.authDisplayNameRequired;
      } else if (name.length > 30) {
        error = l10n.authDisplayNameTooLong;
      } else if (name.length < 2) {
        error = l10n.authDisplayNameMin;
      }
    }
    final _ErrorState old = _nameError.value;
    final int shake = shakeInvalid && error != null ? old.shake + 1 : old.shake;
    if (old.error != error || old.shake != shake) {
      _nameError.value = _ErrorState(error: error, shake: shake);
    }
    widget.onChanged(_username, _nameValid);
    _updateCanContinue();
  }

  void _onUsernameState(UsernameCheckState state) {
    _username = state;
    widget.onChanged(state, _nameValid);
    _updateCanContinue();
  }

  void _updateCanContinue() {
    final bool can = _username == UsernameCheckState.available && _nameValid;
    if (_canContinue.value != can) _canContinue.value = can;
  }

  void _next() {
    _touchedName = true;
    _refreshName(shakeInvalid: true);
    final bool usernameOk = _username == UsernameCheckState.available;
    if (!usernameOk) {
      setState(() => _usernameShake++);
      unawaited(AppHaptics.error());
      widget.usernameFocus.requestFocus();
      return;
    }
    if (!_nameValid) {
      unawaited(AppHaptics.error());
      widget.displayNameFocus.requestFocus();
      return;
    }
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return FocusTraversalGroup(
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UsernameField(
              controller: widget.username,
              focusNode: widget.usernameFocus,
              shakeCount: _usernameShake,
              onStateChanged: _onUsernameState,
              onSubmitted: (_) => widget.displayNameFocus.requestFocus(),
            ),
            const SizedBox(height: AppSizes.xs),
            ValueListenableBuilder<_ErrorState>(
              valueListenable: _nameError,
              builder: (BuildContext context, _ErrorState state, Widget? _) {
                return AuthTextField(
                  controller: widget.displayName,
                  label: l10n.authDisplayName,
                  prefixIcon: PhosphorIconsRegular.smiley,
                  focusNode: widget.displayNameFocus,
                  maxLength: 30,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const <String>[AutofillHints.name],
                  errorText: state.error,
                  shakeCount: state.shake,
                  onSubmitted: (_) => _next(),
                );
              },
            ),
            const SizedBox(height: AppSizes.lg),
            ValueListenableBuilder<bool>(
              valueListenable: _canContinue,
              builder: (BuildContext context, bool can, Widget? _) {
                return AuthButton(
                  label: l10n.authNext,
                  onPressed: can ? _next : null,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalStep extends StatelessWidget {
  const _PersonalStep({
    required this.birthDate,
    required this.birthDateError,
    required this.country,
    required this.gender,
    required this.onBirthDate,
    required this.onCountry,
    required this.onGender,
    required this.onNext,
    super.key,
  });

  final DateTime? birthDate;
  final String? birthDateError;
  final String? country;
  final String? gender;
  final ValueChanged<DateTime> onBirthDate;
  final ValueChanged<String?> onCountry;
  final ValueChanged<String?> onGender;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final bool canContinue = canRegisterWithBirthDate(birthDate);
    final List<(String, String)> genders = <(String, String)>[
      ('male', l10n.profileGenderMale),
      ('female', l10n.profileGenderFemale),
      ('other', l10n.profileGenderOther),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BirthDateField(
          value: birthDate,
          onChanged: onBirthDate,
          errorText: birthDateError,
        ),
        const SizedBox(height: AppSizes.sm),
        CountryField(value: country, onChanged: onCountry),
        const SizedBox(height: AppSizes.lg),
        Text(
          l10n.authGender,
          style: AppTextStyles.label.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Wrap(
          spacing: AppSizes.sm,
          runSpacing: AppSizes.sm,
          children: <Widget>[
            for (final (String value, String label) in genders)
              ChoiceChip(
                label: Text(label),
                selected: gender == value,
                showCheckmark: false,
                labelStyle: AppTextStyles.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: gender == value
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),
                backgroundColor: scheme.surfaceContainerHigh,
                selectedColor: scheme.primary.withValues(alpha: 0.14),
                side: BorderSide(
                  color: gender == value
                      ? scheme.primary
                      : scheme.outlineVariant,
                ),
                shape: const StadiumBorder(),
                onSelected: (bool selected) =>
                    onGender(selected ? value : null),
              ),
          ],
        ),
        const SizedBox(height: AppSizes.xl),
        AuthButton(
          label: l10n.authNext,
          onPressed: canContinue ? onNext : null,
        ),
      ],
    );
  }
}

class _ConsentStep extends StatefulWidget {
  const _ConsentStep({
    required this.usernameState,
    required this.nameValid,
    required this.birthDate,
    required this.busy,
    required this.onSubmit,
    super.key,
  });

  final ValueNotifier<UsernameCheckState> usernameState;
  final ValueNotifier<bool> nameValid;
  final DateTime? birthDate;
  final ValueNotifier<bool> busy;
  final VoidCallback onSubmit;

  @override
  State<_ConsentStep> createState() => _ConsentStepState();
}

class _ConsentStepState extends State<_ConsentStep> {
  bool _terms = false;

  bool get _canSubmit =>
      _terms &&
      widget.usernameState.value == UsernameCheckState.available &&
      widget.nameValid.value &&
      canRegisterWithBirthDate(widget.birthDate) &&
      !widget.busy.value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        widget.usernameState,
        widget.nameValid,
        widget.busy,
      ]),
      builder: (BuildContext context, Widget? _) {
        final bool busy = widget.busy.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthCheckRow(
              value: _terms,
              enabled: !busy,
              onChanged: (bool value) {
                setState(() => _terms = value);
                if (value) unawaited(AppHaptics.tap());
              },
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    l10n.authTermsPrefix,
                    style: AppTextStyles.body.copyWith(color: scheme.onSurface),
                  ),
                  _ConsentLink(
                    text: l10n.aboutTerms,
                    onTap: () => context.push(AppRoutes.terms),
                  ),
                  Text(
                    ' • ',
                    style: AppTextStyles.body.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  _ConsentLink(
                    text: l10n.aboutPrivacy,
                    onTap: () => context.push(AppRoutes.privacy),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.xl),
            AuthButton(
              label: l10n.authSignUp,
              onPressed: _canSubmit ? widget.onSubmit : null,
              loading: busy,
            ),
          ],
        );
      },
    );
  }
}

class _ConsentLink extends StatelessWidget {
  const _ConsentLink({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Text(
        text,
        style: AppTextStyles.body.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
          decorationColor: scheme.primary,
        ),
      ),
    );
  }
}
