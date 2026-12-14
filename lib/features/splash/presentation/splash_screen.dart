import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';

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
    // Replace the splash route so it cannot be reached with back navigation.
    context.go(AppRoutes.latest);
  }

  @override
  Widget build(BuildContext context) {
    final double logoWidth =
        MediaQuery.sizeOf(context).width * AppSizes.splashLogoWidthFactor;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Image.asset(
              AppAssets.logo,
              width: logoWidth,
              filterQuality: FilterQuality.high,
            )
                .animate()
                .fadeIn(duration: 650.ms, curve: Curves.easeOut)
                .scale(
                  begin: const Offset(0.92, 0.92),
                  end: const Offset(1, 1),
                  duration: 800.ms,
                  curve: Curves.easeOutCubic,
                ),
            const SizedBox(height: AppSizes.xl),
            Text(
              AppStrings.appName,
              style: AppTextStyles.wordmark,
            ).animate().fadeIn(
                  delay: 350.ms,
                  duration: 600.ms,
                  curve: Curves.easeOut,
                ),
          ],
        ),
      ),
    );
  }
}
