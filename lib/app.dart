import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/l10n/l10n.dart';
import 'core/router/app_router.dart';
import 'core/widgets/overlay_activity_dismisser.dart';
import 'core/theme/app_scroll_behavior.dart';
import 'core/theme/app_theme.dart';
import 'features/downloads/application/downloads_providers.dart';
import 'features/settings/application/cache_providers.dart';
import 'features/settings/application/settings_providers.dart';
import 'features/settings/domain/app_settings.dart';

class MlordApp extends ConsumerStatefulWidget {
  const MlordApp({super.key});

  @override
  ConsumerState<MlordApp> createState() => _MlordAppState();
}

class _MlordAppState extends ConsumerState<MlordApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Defer the light cleanup until after the first frame, never during splash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref
            .read(cacheMaintenanceProvider)
            .runIfDue(limitMb: ref.read(settingsProvider).cacheLimitMb),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didHaveMemoryPressure() {
    final ImageCache cache = PaintingBinding.instance.imageCache;
    cache.clear();
    cache.clearLiveImages();
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter router = ref.watch(appRouterProvider);
    final AppSettings settings = ref.watch(settingsProvider);
    ref.watch(downloadBootstrapProvider);

    // Old source cache beyond the limits is trimmed when the source changes,
    // and the new limit is applied as soon as it is chosen.
    ref.listen<AppSettings>(settingsProvider, (
      AppSettings? previous,
      AppSettings next,
    ) {
      if (previous == null) return;
      if (previous.activeSourceId != next.activeSourceId ||
          previous.cacheLimitMb != next.cacheLimitMb) {
        unawaited(
          ref
              .read(cacheMaintenanceProvider)
              .maintain(limitMb: next.cacheLimitMb),
        );
      }
    });

    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark(amoled: settings.amoled),
      themeMode: switch (settings.theme) {
        AppThemeChoice.dark => ThemeMode.dark,
        AppThemeChoice.light => ThemeMode.light,
        AppThemeChoice.system => ThemeMode.system,
      },
      themeAnimationDuration: const Duration(milliseconds: 300),
      themeAnimationCurve: Curves.easeOutCubic,
      locale: Locale(settings.languageCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData media = MediaQuery.of(context);
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayStyle(isDark: isDark),
          child: MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(settings.textScale),
            ),
            child: ScrollConfiguration(
              behavior: const AppScrollBehavior(),
              child: OverlayActivityDismisser(
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
    );
  }
}
