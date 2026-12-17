import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../application/username_rules.dart';
import '../domain/account_auth_state.dart';
import 'legal_page.dart';
import 'widgets/auth_widgets.dart';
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

  UsernameCheckState _usernameState = UsernameCheckState.idle;
  bool _terms = false;
  bool _age = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _displayName.dispose();
    super.dispose();
  }

  BuildContext get _overlayContext =>
      rootNavigatorKey.currentState?.overlay?.context ?? context;

  bool get _canSubmit =>
      !_busy &&
      _displayName.text.trim().isNotEmpty &&
      _displayName.text.trim().length <= 40 &&
      _usernameState == UsernameCheckState.available &&
      _terms &&
      _age;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final AppLocalizations l10n = context.l10n;
    final BuildContext? navContext = rootNavigatorKey.currentContext;
    final GoRouter? router = navContext == null ? null : GoRouter.of(navContext);
    final AccountController controller = ref.read(accountProvider.notifier);
    final String? uid = widget.state.uid;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await controller.createProfile(
        username: sanitizeUsername(_username.text),
        displayName: _displayName.text.trim(),
        ageConfirmed: true,
        termsAccepted: true,
      );
      if (router != null && uid != null && !controller.isOnboarded(uid)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          router.push(AppRoutes.onboarding);
        });
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = authErrorMessage(l10n, error));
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
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSizes.xl,
              AppSizes.xl,
              AppSizes.xl,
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
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Material(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusXXl),
                    child: Container(
                      padding: const EdgeInsets.all(AppSizes.xl),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppSizes.radiusXXl),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Center(
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                PhosphorIconsRegular.user,
                                size: 28,
                                color: scheme.primary,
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
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            l10n.authCompleteSubtitle,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSizes.lg),
                          UsernameField(
                            controller: _username,
                            enabled: !_busy,
                            checkInitial: true,
                            onStateChanged: (UsernameCheckState state) {
                              if (mounted) {
                                setState(() => _usernameState = state);
                              }
                            },
                          ),
                          const SizedBox(height: AppSizes.md),
                          TextField(
                            controller: _displayName,
                            enabled: !_busy,
                            maxLength: 40,
                            textCapitalization: TextCapitalization.words,
                            style: AppTextStyles.body,
                            onChanged: (_) => setState(() {}),
                            decoration: authInputDecoration(
                              context,
                              label: l10n.authDisplayName,
                              prefixIcon: const Icon(
                                PhosphorIconsRegular.smiley,
                                size: 19,
                              ),
                              counterText: '',
                            ),
                          ),
                          const SizedBox(height: AppSizes.md),
                          _ConsentRow(
                            value: _terms,
                            enabled: !_busy,
                            onChanged: (bool value) =>
                                setState(() => _terms = value),
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  l10n.authTermsPrefix,
                                  style: AppTextStyles.body.copyWith(
                                    color: scheme.onSurface,
                                  ),
                                ),
                                InkWell(
                                  onTap: () => showLegalDialog(
                                    _overlayContext,
                                    privacy: false,
                                  ),
                                  child: Text(
                                    l10n.aboutTerms,
                                    style: AppTextStyles.body.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                      decorationColor: scheme.primary,
                                    ),
                                  ),
                                ),
                                Text(
                                  ' • ',
                                  style: AppTextStyles.body.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                InkWell(
                                  onTap: () => showLegalDialog(
                                    _overlayContext,
                                    privacy: true,
                                  ),
                                  child: Text(
                                    l10n.aboutPrivacy,
                                    style: AppTextStyles.body.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                      decorationColor: scheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSizes.sm),
                          _ConsentRow(
                            value: _age,
                            enabled: !_busy,
                            onChanged: (bool value) =>
                                setState(() => _age = value),
                            child: Text(
                              l10n.authAgeConfirm,
                              style: AppTextStyles.body.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          if (_error != null) ...<Widget>[
                            const SizedBox(height: AppSizes.md),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.label.copyWith(
                                color: scheme.error,
                              ),
                            ),
                          ],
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
    );
  }
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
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
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: child,
          ),
        ),
      ],
    );
  }
}
