import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/pending_route.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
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
    final String? pending = pendingNotificationRoute.value;
    pendingNotificationRoute.value = null;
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
