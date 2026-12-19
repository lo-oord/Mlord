import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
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
import '../domain/account_auth_state.dart';
import 'widgets/auth_widgets.dart';

class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({required this.email, super.key});

  final String email;

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage> {
  Timer? _timer;
  Timer? _advanceTimer;
  Timer? _pollTimer;
  int _cooldown = 0;
  bool _busy = false;
  bool _checking = false;
  bool _advancing = false;
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AccountAuthState>(accountProvider, (
      AccountAuthState? previous,
      AccountAuthState next,
    ) {
      _advanceIfVerified(next);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _advanceIfVerified(ref.read(accountProvider));
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (Timer timer) {
      if (!mounted || _advancing) {
        timer.cancel();
        return;
      }
      unawaited(ref.read(accountProvider.notifier).refresh());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _advanceTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  void _advanceIfVerified(AccountAuthState state) {
    if (!mounted || _advancing) return;
    if (state.status == AccountStatus.authenticated ||
        state.status == AccountStatus.needsProfile) {
      _advancing = true;
      _timer?.cancel();
      _pollTimer?.cancel();
      unawaited(AppHaptics.success());
      setState(() => _verified = true);
      _advanceTimer = Timer(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        context.go(
          state.status == AccountStatus.authenticated && needsOnboarding(ref)
              ? AppRoutes.onboarding
              : AppRoutes.settings,
        );
      });
    }
  }

  String get _maskedEmail {
    final String email = widget.email.trim();
    final int at = email.indexOf('@');
    if (at <= 1) return email;
    final String local = email.substring(0, at);
    final String domain = email.substring(at);
    final int visible = local.length <= 3 ? 1 : 2;
    final String hidden = '•' * (local.length - visible).clamp(1, 6);
    return '${local.substring(0, visible)}$hidden$domain';
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _cooldown = _cooldown - 1);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  Future<void> _checkVerified() async {
    if (_busy || _checking || _verified) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _checking = true);
    try {
      await ref.read(accountProvider.notifier).refresh();
      if (!mounted) return;
      final AccountAuthState state = ref.read(accountProvider);
      if (state.status == AccountStatus.authenticated ||
          state.status == AccountStatus.needsProfile) {
        _advanceIfVerified(state);
        return;
      }
      unawaited(AppHaptics.error());
      AppToast.warning(context, l10n.authVerifyNotYet);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    if (_busy || _cooldown > 0) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .resendConfirmation(widget.email.trim());
      if (!mounted) return;
      unawaited(AppHaptics.success());
      AppToast.success(context, l10n.authResendSent);
      _startCooldown();
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(AppHaptics.error());
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _goBack() async {
    try {
      await ref.read(accountProvider.notifier).signOut();
    } on Object {
      // Leaving the verify screen always goes back to sign in.
    }
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final AppLocalizations l10n = context.l10n;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final Widget icon = Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: _verified
            ? semantic.successContainer
            : scheme.surfaceContainerHigh,
        shape: BoxShape.circle,
        border: Border.all(
          color: _verified
              ? semantic.success.withValues(alpha: 0.5)
              : scheme.outlineVariant,
        ),
      ),
      child: Icon(
        _verified
            ? PhosphorIconsRegular.checkCircle
            : PhosphorIconsRegular.envelopeSimple,
        size: 44,
        color: _verified ? semantic.success : scheme.primary,
      ),
    );

    final Widget animatedIcon = reduceMotion
        ? icon
        : _verified
        ? icon
              .animate()
              .scale(
                begin: const Offset(0.7, 0.7),
                end: const Offset(1, 1),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
              )
              .fadeIn(duration: const Duration(milliseconds: 160))
        : icon
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .moveY(
                begin: 0,
                end: -5,
                duration: const Duration(milliseconds: 1400),
                curve: Curves.easeInOut,
              );

    return AuthScaffold(
      title: l10n.authVerifyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(child: animatedIcon),
          const SizedBox(height: AppSizes.xl),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.lg,
              vertical: AppSizes.md,
            ),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Text(
              _maskedEmail,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.title.copyWith(
                fontSize: 16,
                color: scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppSizes.xl),
          AuthButton(
            label: l10n.authVerifyContinue,
            onPressed: _verified || _busy ? null : _checkVerified,
            loading: _checking,
          ),
          const SizedBox(height: AppSizes.sm),
          AuthButton(
            label: _cooldown > 0
                ? l10n.authResendIn('$_cooldown')
                : l10n.authResend,
            onPressed: _verified || _busy || _checking || _cooldown > 0
                ? null
                : _resend,
            loading: _busy,
            variant: AuthButtonVariant.secondary,
          ),
          const SizedBox(height: AppSizes.sm),
          AuthButton(
            label: l10n.authChangeEmailBack,
            onPressed: _busy || _checking || _verified ? null : _goBack,
            variant: AuthButtonVariant.secondary,
          ),
        ],
      ),
    );
  }
}
