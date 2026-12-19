import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/diagnostics/app_diagnostics.dart';
import 'core/l10n/l10n.dart';
import 'core/router/app_navigation_state.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/services/connectivity_service.dart';
import 'core/widgets/overlay_activity_dismisser.dart';
import 'core/theme/app_scroll_behavior.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_toast.dart';
import 'features/account/application/account_providers.dart';
import 'features/account/application/app_lock.dart';
import 'features/account/domain/account_auth_state.dart';
import 'features/account/presentation/app_lock_overlay.dart';
import 'features/account/presentation/complete_profile_overlay.dart';
import 'features/downloads/application/downloads_providers.dart';
import 'features/notifications/application/notification_bootstrap.dart';
import 'features/settings/application/cache_providers.dart';
import 'features/settings/application/settings_providers.dart';
import 'features/settings/domain/app_settings.dart';
import 'features/sync/application/sync_controller.dart';
import 'features/sync/domain/sync_models.dart';
import 'features/sync/presentation/sync_conflict_overlay.dart';

class MlordApp extends ConsumerStatefulWidget {
  const MlordApp({super.key});

  @override
  ConsumerState<MlordApp> createState() => _MlordAppState();
}

class _MlordAppState extends ConsumerState<MlordApp>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late String _displayLocale;
  late final AnimationController _localeVeil = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
  );
  bool _localeTransitioning = false;
  String? _pendingLocale;

  bool get _reduceMotion =>
      WidgetsBinding.instance.platformDispatcher.accessibilityFeatures
          .disableAnimations;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _displayLocale = ref.read(settingsProvider).languageCode;
    // Defer the light cleanup until after the first frame, never during splash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StartupTrace.markFirstFrame();
      if (!mounted) return;
      unawaited(
        ref
            .read(cacheMaintenanceProvider)
            .runIfDue(limitMb: ref.read(settingsProvider).cacheLimitMb),
      );
      ref
          .read(syncControllerProvider.notifier)
          .handleAccount(ref.read(accountProvider));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      ref.read(appLockProvider.notifier).onPaused();
    }
    if (state == AppLifecycleState.resumed) {
      ref.read(appLockProvider.notifier).onResumed();
      ref.read(connectivityProvider.notifier).onAppResumed();
      ref.read(syncControllerProvider.notifier).onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _localeVeil.dispose();
    super.dispose();
  }

  @override
  void didHaveMemoryPressure() {
    final ImageCache cache = PaintingBinding.instance.imageCache;
    cache.clear();
    cache.clearLiveImages();
  }

  /// Fades the whole app out, swaps the locale while the screen is covered and
  /// fades it back in. The router and every page state stay alive.
  void _changeLocale(String code) {
    if (code == _displayLocale) return;
    if (_reduceMotion) {
      if (mounted) setState(() => _displayLocale = code);
      return;
    }
    if (_localeTransitioning) {
      _pendingLocale = code;
      return;
    }
    _localeTransitioning = true;
    unawaited(_runLocaleTransition(code));
  }

  Future<void> _runLocaleTransition(String code) async {
    String next = code;
    while (mounted && next != _displayLocale) {
      try {
        await _localeVeil.forward().orCancel;
      } on TickerCanceled {
        _localeTransitioning = false;
        return;
      }
      if (!mounted) return;
      setState(() => _displayLocale = next);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      if (!mounted) return;
      try {
        await _localeVeil.reverse().orCancel;
      } on TickerCanceled {
        _localeTransitioning = false;
        return;
      }
      final String? pending = _pendingLocale;
      _pendingLocale = null;
      if (pending == null || pending == _displayLocale) break;
      next = pending;
    }
    _localeTransitioning = false;
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter router = ref.watch(appRouterProvider);
    final AppSettings settings = ref.watch(settingsProvider);
    final AccountAuthState account = ref.watch(accountProvider);
    final SyncUiState sync = ref.watch(syncControllerProvider);
    final AppLockState lock = ref.watch(appLockProvider);
    ref.watch(downloadBootstrapProvider);
    ref.watch(notificationBootstrapProvider);

    ref.listen<AccountAuthState>(accountProvider, (
      AccountAuthState? previous,
      AccountAuthState next,
    ) {
      ref.read(syncControllerProvider.notifier).handleAccount(next);
    });

    ref.listen<ConnectivityState>(connectivityProvider, (
      ConnectivityState? previous,
      ConnectivityState next,
    ) {
      final BuildContext? toastContext =
          rootNavigatorKey.currentState?.overlay?.context;
      if (toastContext == null) return;
      final bool wasOffline = previous?.quality == NetworkQuality.offline;
      final bool nowOffline = next.quality == NetworkQuality.offline;
      if (!wasOffline && nowOffline) {
        AppToast.warning(toastContext, toastContext.l10n.networkOffline);
      } else if (wasOffline && !nowOffline) {
        AppToast.success(toastContext, toastContext.l10n.networkBack);
      }
    });

    ref.listen<SyncUiState>(syncControllerProvider, (
      SyncUiState? previous,
      SyncUiState next,
    ) {
      final BuildContext? toastContext =
          rootNavigatorKey.currentState?.overlay?.context;
      if (toastContext == null) return;
      if (next.firstSyncToastTick > (previous?.firstSyncToastTick ?? 0)) {
        AppToast.success(toastContext, toastContext.l10n.syncToastFirstSuccess);
      }
      if (next.reauthToastTick > (previous?.reauthToastTick ?? 0)) {
        AppToast.warning(toastContext, toastContext.l10n.syncToastNeedsRelogin);
      }
    });

    ref.listen<AccountAuthState>(accountProvider, (
      AccountAuthState? previous,
      AccountAuthState next,
    ) {
      if (next.recoveryTick > (previous?.recoveryTick ?? 0) &&
          ref.read(appNavigationStateProvider).splashDone) {
        ref.read(accountProvider.notifier).clearRecovery();
        router.push(AppRoutes.resetPassword);
      }
    });

    // Old source cache beyond the limits is trimmed when the source changes,
    // and the new limit is applied as soon as it is chosen.
    ref.listen<AppSettings>(settingsProvider, (
      AppSettings? previous,
      AppSettings next,
    ) {
      if (previous == null) return;
      if (previous.languageCode != next.languageCode) {
        _changeLocale(next.languageCode);
      }
      if (previous.activeSourceId != next.activeSourceId ||
          previous.cacheLimitMb != next.cacheLimitMb) {
        unawaited(
          ref
              .read(cacheMaintenanceProvider)
              .maintain(limitMb: next.cacheLimitMb),
        );
      }
    });

    final Duration themeDuration = _reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 320);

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
      themeAnimationDuration: themeDuration,
      themeAnimationCurve: Curves.easeInOutCubic,
      locale: Locale(_displayLocale),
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
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ScrollConfiguration(
                  behavior: const AppScrollBehavior(),
                  child: OverlayActivityDismisser(
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                AnimatedBuilder(
                  animation: _localeVeil,
                  builder: (BuildContext veilContext, Widget? _) {
                    final double value = _localeVeil.value;
                    if (value <= 0) return const SizedBox.shrink();
                    return IgnorePointer(
                      ignoring: value <= 0.001,
                      child: ColoredBox(
                        color: Theme.of(
                          veilContext,
                        ).colorScheme.surfaceContainerLowest.withValues(
                          alpha: value,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    );
                  },
                ),
                if (account.needsProfile)
                  CompleteProfileOverlay(state: account),
                if (sync.conflict != null)
                  SyncConflictOverlay(conflict: sync.conflict!),
                if (lock.locked) const AppLockOverlay(),
              ],
            ),
          ),
        );
      },
    );
  }
}
