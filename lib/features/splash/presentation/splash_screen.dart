import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_navigation_state.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/pending_route.dart';
import '../../account/application/account_providers.dart';
import '../../account/domain/account_auth_state.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const Duration _splashDuration = Duration(milliseconds: 2200);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_splashDuration, _goHome);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goHome() {
    if (!mounted) return;
    ref.read(appNavigationStateProvider).splashDone = true;
    final String? pending = pendingNotificationRoute.value;
    pendingNotificationRoute.value = null;

    final AccountAuthState account = ref.read(accountProvider);
    if (account.recoveryTick > 0) {
      ref.read(accountProvider.notifier).clearRecovery();
      context.go(AppRoutes.resetPassword);
      return;
    }
    if (pending == null && needsOnboarding(ref)) {
      context.go(AppRoutes.onboarding);
      return;
    }
    // Replace the splash route so it cannot be reached with back navigation.
    context.go(pending ?? AppRoutes.latest);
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
