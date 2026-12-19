import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_toast.dart';
import '../application/account_providers.dart';
import '../application/auth_error_messages.dart';
import '../domain/account_auth_state.dart';
import '../domain/auth_repository.dart';
import 'widgets/auth_widgets.dart';

/// First-run welcome screen: short phrase and the three entry paths.
class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  bool _googleBusy = false;

  Future<void> _google() async {
    if (_googleBusy) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _googleBusy = true);
    try {
      await ref.read(accountProvider.notifier).signInWithGoogle();
      if (!mounted) return;
      unawaited(AppHaptics.success());
      final AccountAuthState account = ref.read(accountProvider);
      if (account.status == AccountStatus.unverified) {
        context.go(
          '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(account.email ?? '')}',
        );
        return;
      }
      if (account.status == AccountStatus.authenticated &&
          needsOnboarding(ref)) {
        context.go(AppRoutes.onboarding);
        return;
      }
      context.go(AppRoutes.latest);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pageHorizontalPadding,
                vertical: AppSizes.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: AppSizes.xxl),
                    Center(
                      child: Image.asset(
                        'assets/images/logo.png',
                        height: 86,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    Text(
                      l10n.welcomeTagline,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 15,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSizes.xxxl),
                    AuthButton(
                      label: l10n.authSignUp,
                      onPressed: _googleBusy
                          ? null
                          : () => context.push(AppRoutes.register),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    AuthButton(
                      label: l10n.authSignIn,
                      onPressed: _googleBusy
                          ? null
                          : () => context.push(AppRoutes.login),
                      variant: AuthButtonVariant.secondary,
                    ),
                    const SizedBox(height: AppSizes.lg),
                    const OrDivider(),
                    const SizedBox(height: AppSizes.lg),
                    GoogleAuthButton(
                      onPressed: _googleBusy ? null : _google,
                      loading: _googleBusy,
                    ),
                    const SizedBox(height: AppSizes.md),
                    TextButton(
                      onPressed: _googleBusy
                          ? null
                          : () => context.go(AppRoutes.latest),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: scheme.onSurfaceVariant,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            l10n.welcomeSkip,
                            style: AppTextStyles.label.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: AppSizes.xs),
                          Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? PhosphorIconsRegular.arrowLeft
                                : PhosphorIconsRegular.arrowRight,
                            size: 15,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
