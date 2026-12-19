import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/forgot_password_page.dart';
import '../../features/account/presentation/legal_page.dart';
import '../../features/account/presentation/login_page.dart';
import '../../features/account/presentation/onboarding_page.dart';
import '../../features/account/presentation/profile_page.dart';
import '../../features/account/presentation/reset_password_page.dart';
import '../../features/account/presentation/security_page.dart';
import '../../features/account/presentation/signup_page.dart';
import '../../features/account/presentation/verify_email_page.dart';
import '../../features/account/presentation/welcome_page.dart';
import '../../features/explore/presentation/explore_page.dart';
import '../../features/home/presentation/home_shell.dart';
import '../../features/downloads/presentation/downloads_page.dart';
import '../../features/latest/presentation/latest_page.dart';
import '../../features/manga_details/presentation/manga_details_page.dart';
import '../../features/reader/presentation/reader_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/library/presentation/library_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../core/widgets/app_popup_menu.dart';
import 'app_routes.dart';
import 'overlay_route_observer.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((ref) {
  final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    observers: <NavigatorObserver>[OverlayDismissObserver()],
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: const SplashScreen(),
            transitionDuration: const Duration(milliseconds: 420),
            transitionsBuilder:
                (
                  BuildContext context,
                  Animation<double> animation,
                  Animation<double> secondaryAnimation,
                  Widget child,
                ) {
                  return FadeTransition(
                    opacity: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                    child: child,
                  );
                },
          );
        },
      ),
      GoRoute(
        path: '/manga/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: MangaDetailsPage(
              mangaId: state.pathParameters['id'] ?? '',
              sourceId: state.uri.queryParameters['source'] ?? '',
            ),
            transitionDuration: const Duration(milliseconds: 320),
            transitionsBuilder:
                (
                  BuildContext context,
                  Animation<double> animation,
                  Animation<double> secondaryAnimation,
                  Widget child,
                ) {
                  return FadeTransition(
                    opacity: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                    child: SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: const Offset(0, 0.04),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                      child: child,
                    ),
                  );
                },
          );
        },
      ),
      GoRoute(
        path: '/manga/:id/chapter/:chapter',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: ReaderPageScreen(
              mangaId: state.pathParameters['id'] ?? '',
              sourceId: state.uri.queryParameters['source'] ?? '',
              chapterNumber:
                  double.tryParse(state.pathParameters['chapter'] ?? '') ?? 1,
            ),
            transitionDuration: const Duration(milliseconds: 280),
            transitionsBuilder:
                (
                  BuildContext context,
                  Animation<double> animation,
                  Animation<double> secondaryAnimation,
                  Widget child,
                ) {
                  return FadeTransition(
                    opacity: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                    child: child,
                  );
                },
          );
        },
      ),
      GoRoute(
        path: AppRoutes.welcome,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.welcome, page: const WelcomePage()),
      ),
      GoRoute(
        path: AppRoutes.login,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.login, page: const LoginPage()),
      ),
      GoRoute(
        path: AppRoutes.register,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.register, page: const SignUpPage()),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) => _subPage(
          path: AppRoutes.verifyEmail,
          page: VerifyEmailPage(
            email: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final Object? extra = state.extra;
          return _subPage(
            path: AppRoutes.forgotPassword,
            page: ForgotPasswordPage(
              initialEmail: extra is String ? extra : '',
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.resetPassword, page: const ResetPasswordPage()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.onboarding, page: const OnboardingPage()),
      ),
      GoRoute(
        path: AppRoutes.profile,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.profile, page: const ProfilePage()),
      ),
      GoRoute(
        path: AppRoutes.security,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.security, page: const SecurityPage()),
      ),
      GoRoute(
        path: AppRoutes.terms,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.terms, page: const LegalPage(isPrivacy: false)),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.privacy, page: const LegalPage(isPrivacy: true)),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) => _subPage(
          path: AppRoutes.notifications,
          page: const NotificationsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.downloads,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            _subPage(path: AppRoutes.downloads, page: const DownloadsPage()),
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return HomeShell(navigationShell: navigationShell);
            },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.latest,
                builder: (BuildContext context, GoRouterState state) =>
                    const LatestPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.explore,
                builder: (BuildContext context, GoRouterState state) =>
                    const ExplorePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.library,
                builder: (BuildContext context, GoRouterState state) =>
                    const LibraryPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.settings,
                builder: (BuildContext context, GoRouterState state) =>
                    const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  PopupOverlayController.instance.backButtonDispatcher =
      router.backButtonDispatcher;
  ref.onDispose(router.dispose);
  return router;
});

/// Full-screen sub pages above the shell, so the bottom bar stays hidden.
CustomTransitionPage<void> _subPage({
  required String path,
  required Widget page,
}) {
  return CustomTransitionPage<void>(
    key: ValueKey<String>(path),
    child: page,
    transitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          final Animation<double> curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.035),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
  );
}
