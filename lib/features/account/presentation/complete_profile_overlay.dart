import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_toast.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../application/birth_date.dart';
import '../application/username_rules.dart';
import '../domain/account_auth_state.dart';
import '../domain/auth_repository.dart';
import 'legal_page.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/birth_date_field.dart';
import 'widgets/country_field.dart';
import 'widgets/username_field.dart';

/// Non-dismissible overlay shown when a signed-in user has no profile row yet
/// (for example after the first Google sign-in).
class CompleteProfileOverlay extends ConsumerStatefulWidget {
  const CompleteProfileOverlay({required this.state, super.key});

  final AccountAuthState state;

  @override
  ConsumerState<CompleteProfileOverlay> createState() =>
      _CompleteProfileOverlayState();
}

class _CompleteProfileOverlayState
    extends ConsumerState<CompleteProfileOverlay> {
  late final TextEditingController _username = TextEditingController(
    text: usernameFromEmail(widget.state.email ?? ''),
  );
  late final TextEditingController _displayName = TextEditingController(
    text: widget.state.fallbackDisplayName,
  );
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _displayNameFocus = FocusNode();

  UsernameCheckState _usernameState = UsernameCheckState.idle;
  DateTime? _birthDate;
  DateTime? _birthDateError;
  String? _country;
  bool _terms = false;
  bool _busy = false;
  bool _touchedName = false;
  int _usernameShake = 0;
  int _nameShake = 0;

  @override
  void initState() {
    super.initState();
    _displayNameFocus.addListener(_onNameFocus);
  }

  @override
  void dispose() {
    _displayNameFocus.removeListener(_onNameFocus);
    _usernameFocus.dispose();
    _displayNameFocus.dispose();
    _username.dispose();
    _displayName.dispose();
    super.dispose();
  }

  void _onNameFocus() {
    if (!_displayNameFocus.hasFocus && !_touchedName && mounted) {
      setState(() => _touchedName = true);
    }
  }

  BuildContext get _overlayContext =>
      rootNavigatorKey.currentState?.overlay?.context ?? context;

  bool get _nameValid {
    final String name = _displayName.text.trim();
    return name.length >= 2 && name.length <= 30;
  }

  bool get _canSubmit =>
      !_busy &&
      _nameValid &&
      _usernameState == UsernameCheckState.available &&
      _terms &&
      canRegisterWithBirthDate(_birthDate);

  void _setBirthDate(DateTime date) {
    setState(() {
      _birthDate = date;
      _birthDateError = canRegisterWithBirthDate(date) ? null : date;
    });
  }

  String? get _birthDateErrorText {
    if (_birthDateError == null) return null;
    final AppLocalizations l10n = context.l10n;
    if (!isAtLeastAge(_birthDateError!, minimumAccountAge)) {
      return l10n.authBirthDateUnderage;
    }
    return l10n.authBirthDateInvalid;
  }

  String? get _nameError {
    if (!_touchedName && !_busy) return null;
    final String name = _displayName.text.trim();
    final AppLocalizations l10n = context.l10n;
    if (name.isEmpty) return l10n.authDisplayNameRequired;
    if (name.length > 30) return l10n.authDisplayNameTooLong;
    if (name.length < 2) return l10n.authDisplayNameMin;
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    _touchedName = true;
    final bool usernameOk = _usernameState == UsernameCheckState.available;
    if (!usernameOk || !_nameValid) {
      setState(() {
        if (!usernameOk) _usernameShake++;
        if (!_nameValid) _nameShake++;
      });
      unawaited(AppHaptics.error());
      if (!usernameOk) {
        _usernameFocus.requestFocus();
      } else {
        _displayNameFocus.requestFocus();
      }
      return;
    }
    if (!_terms) {
      unawaited(AppHaptics.error());
      AppToast.error(context, context.l10n.authTermsRequired);
      return;
    }
    if (!canRegisterWithBirthDate(_birthDate)) {
      unawaited(AppHaptics.error());
      AppToast.error(
        context,
        _birthDate == null
            ? context.l10n.authBirthDateRequired
            : (_birthDateErrorText ?? context.l10n.authBirthDateUnderage),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final AppLocalizations l10n = context.l10n;
    final BuildContext? navContext = rootNavigatorKey.currentContext;
    final GoRouter? router = navContext == null ? null : GoRouter.of(navContext);
    final AccountController controller = ref.read(accountProvider.notifier);
    final String? uid = widget.state.uid;
    setState(() => _busy = true);
    try {
      await controller.createProfile(
        username: sanitizeUsername(_username.text),
        displayName: _displayName.text.trim(),
        birthDate: _birthDate!,
        country: _country,
        termsAccepted: true,
      );
      if (!mounted) return;
      unawaited(AppHaptics.success());
      if (router != null && uid != null && !controller.isOnboarded(uid)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          router.push(AppRoutes.onboarding);
        });
      }
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(AppHaptics.error());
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

  Future<void> _cancel() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(accountProvider.notifier).signOut();
    } on Object {
      // The overlay closes when the session is gone.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final MediaQueryData media = MediaQuery.of(context);

    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.62),
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                AppSizes.lg,
                AppSizes.xl,
                AppSizes.lg,
                AppSizes.xl + media.viewInsets.bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      media.size.height -
                      media.padding.top -
                      media.padding.bottom -
                      AppSizes.xxl * 2,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Material(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusXXl),
                      child: Container(
                        padding: const EdgeInsets.all(AppSizes.xl),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusXXl,
                          ),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: FocusTraversalGroup(
                          child: AutofillGroup(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Center(
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerHigh,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: scheme.outlineVariant,
                                      ),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Image.asset(
                                        'assets/icons/google_g.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSizes.md),
                                Text(
                                  l10n.authCompleteTitle,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.title.copyWith(
                                    fontSize: 20,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: AppSizes.lg),
                                UsernameField(
                                  controller: _username,
                                  enabled: !_busy,
                                  focusNode: _usernameFocus,
                                  shakeCount: _usernameShake,
                                  checkInitial: true,
                                  onStateChanged: (UsernameCheckState state) {
                                    if (mounted) {
                                      setState(() => _usernameState = state);
                                    }
                                  },
                                  onSubmitted: (_) =>
                                      _displayNameFocus.requestFocus(),
                                ),
                                const SizedBox(height: AppSizes.xs),
                                AuthTextField(
                                  controller: _displayName,
                                  label: l10n.authDisplayName,
                                  prefixIcon: PhosphorIconsRegular.smiley,
                                  enabled: !_busy,
                                  focusNode: _displayNameFocus,
                                  maxLength: 30,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const <String>[
                                    AutofillHints.name,
                                  ],
                                  errorText: _nameError,
                                  shakeCount: _nameShake,
                                  onChanged: (_) {
                                    if (_touchedName) setState(() {});
                                  },
                                  onSubmitted: (_) => _submit(),
                                ),
                                const SizedBox(height: AppSizes.sm),
                                BirthDateField(
                                  value: _birthDate,
                                  enabled: !_busy,
                                  errorText: _birthDateErrorText,
                                  onChanged: _setBirthDate,
                                ),
                                const SizedBox(height: AppSizes.sm),
                                CountryField(
                                  value: _country,
                                  enabled: !_busy,
                                  onChanged: (String? code) =>
                                      setState(() => _country = code),
                                ),
                                const SizedBox(height: AppSizes.xs),
                                AuthCheckRow(
                                  value: _terms,
                                  enabled: !_busy,
                                  onChanged: (bool value) {
                                    setState(() => _terms = value);
                                    if (value) unawaited(AppHaptics.tap());
                                  },
                                  child: Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        l10n.authTermsPrefix,
                                        style: AppTextStyles.body.copyWith(
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                      _LegalLink(
                                        text: l10n.aboutTerms,
                                        onTap: () => showLegalDialog(
                                          _overlayContext,
                                          privacy: false,
                                        ),
                                      ),
                                      Text(
                                        ' • ',
                                        style: AppTextStyles.body.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      _LegalLink(
                                        text: l10n.aboutPrivacy,
                                        onTap: () => showLegalDialog(
                                          _overlayContext,
                                          privacy: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSizes.lg),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: AuthButton(
                                        label: l10n.cancel,
                                        onPressed: _busy ? null : _cancel,
                                        variant: AuthButtonVariant.secondary,
                                      ),
                                    ),
                                    const SizedBox(width: AppSizes.md),
                                    Expanded(
                                      flex: 2,
                                      child: AuthButton(
                                        label: l10n.authCompleteSubmit,
                                        onPressed: _canSubmit ? _submit : null,
                                        loading: _busy,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.text, required this.onTap});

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
