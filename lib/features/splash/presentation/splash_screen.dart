import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_navigation_state.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/pending_route.dart';
import '../../../core/storage/preferences_provider.dart';
import '../../account/application/account_providers.dart';
import '../../account/domain/account_auth_state.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const Duration _splashDuration = Duration(milliseconds: 2200);
  static const String _welcomeShownKey = 'welcome.shown';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_splashDuration, () {
      unawaited(_goHome());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _goHome() async {
    if (!mounted) return;
    ref.read(appNavigationStateProvider).splashDone = true;
    final String? pending = pendingNotificationRoute.value;
    pendingNotificationRoute.value = null;

    final AccountAuthState initial = ref.read(accountProvider);
    if (initial.recoveryTick > 0) {
      ref.read(accountProvider.notifier).clearRecovery();
      context.go(AppRoutes.resetPassword);
      return;
    }
    if (pending != null) {
      context.go(pending);
      return;
    }

    // Give the silent session check a moment to finish before choosing welcome.
    int attempts = 0;
    while (mounted && attempts < 8) {
      final AccountAuthState current = ref.read(accountProvider);
      final bool hasFirebaseUser =
          ref.read(firebaseReadyProvider) &&
          FirebaseAuth.instance.currentUser != null;
      if (!hasFirebaseUser || current.status != AccountStatus.guest) break;
      await Future<void>.delayed(const Duration(milliseconds: 250));
      attempts++;
    }
    if (!mounted) return;

    final AccountAuthState account = ref.read(accountProvider);
    if (account.status == AccountStatus.unverified) {
      context.go(
        '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(account.email ?? '')}',
      );
      return;
    }
    if (account.status == AccountStatus.guest) {
      final prefs = ref.read(sharedPreferencesProvider);
      final bool shown = prefs.getBool(_welcomeShownKey) ?? false;
      if (!shown) {
        await prefs.setBool(_welcomeShownKey, true);
        if (!mounted) return;
        context.go(AppRoutes.welcome);
        return;
      }
      context.go(AppRoutes.latest);
      return;
    }
    if (needsOnboarding(ref)) {
      context.go(AppRoutes.onboarding);
      return;
    }
    context.go(AppRoutes.latest);
  }

  @override
  Widget build(BuildContext context) {
    final double logoWidth =
        MediaQuery.sizeOf(context).width * AppSizes.splashLogoWidthFactor;

    return Scaffold(
      body: Center(
        child: Image.asset(
          AppAssets.splashLogo,
          width: logoWidth,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
