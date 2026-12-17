import 'dart:async';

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
  int _cooldown = 0;
  bool _busy = false;
  bool _advancing = false;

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
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _advanceIfVerified(AccountAuthState state) {
    if (!mounted || _advancing) return;
    if (state.status == AccountStatus.authenticated ||
        state.status == AccountStatus.needsProfile) {
      _advancing = true;
      _timer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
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

  Future<void> _resend() async {
    if (_busy || _cooldown > 0) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await ref
          .read(accountProvider.notifier)
          .resendConfirmation(widget.email.trim());
      if (!mounted) return;
      AppToast.success(context, l10n.authResendSent);
      _startCooldown();
    } on Object catch (error) {
      if (!mounted) return;
      AppToast.error(context, authErrorMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AuthScaffold(
      icon: PhosphorIconsRegular.envelopeSimple,
      title: l10n.authVerifyTitle,
      subtitle: l10n.authVerifySubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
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
              style: AppTextStyles.title.copyWith(color: scheme.onSurface),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Text(
            l10n.authVerifyInstruction,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSizes.xl),
          AuthButton(
            label: _cooldown > 0
                ? l10n.authResendIn('$_cooldown')
                : l10n.authResend,
            onPressed: _cooldown > 0 ? null : _resend,
            loading: _busy,
            variant: AuthButtonVariant.secondary,
          ),
          const SizedBox(height: AppSizes.md),
          AuthButton(
            label: l10n.authChangeEmailBack,
            onPressed: _busy ? null : _goBack,
            variant: AuthButtonVariant.secondary,
          ),
        ],
      ),
    );
  }
}
