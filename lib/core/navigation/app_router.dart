import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../features/authentication/controllers/auth_controller.dart';
import '../../features/authentication/screens/change_pwd_screen.dart';
import '../../features/authentication/screens/forgotpwd_screen.dart';
import '../../features/authentication/screens/mobile_auth_screen.dart';
import '../../features/authentication/screens/otp_screen.dart';
import '../../features/authentication/screens/resetpwd_screen.dart';
import '../../features/home/screens/home_screen.dart';
import 'app_routes.dart';
import 'router_refresh_notifier.dart';

class AppRouter {
  AppRouter({required AuthController authController})
    : _authController = authController,
      _refreshNotifier = RouterRefreshNotifier(authController.currentUser);
  final AuthController _authController;
  final RouterRefreshNotifier _refreshNotifier;
  late final GoRouter router = GoRouter(
    navigatorKey: Get.key,
    initialLocation: '/login',
    refreshListenable: _refreshNotifier,
    redirect: (context, state) {
      final signedIn = _authController.isAuthenticated;
      final auth = AppRoutes.isAuthLocation(state.matchedLocation);
      if (!signedIn && !auth) return '/login';
      if (signedIn && auth) return '/calendar';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: AppRoutes.loginName,
        pageBuilder: (_, state) => const NoTransitionPage(
          key: ValueKey('mobile-auth-page'),
          child: MobileAuthScreen(key: ValueKey('mobile-auth-screen')),
        ),
      ),
      GoRoute(
        path: '/user_signup',
        name: AppRoutes.userSignupName,
        pageBuilder: (_, state) => const NoTransitionPage(
          key: ValueKey('mobile-auth-page'),
          child: MobileAuthScreen(
            key: ValueKey('mobile-auth-screen'),
            register: true,
          ),
        ),
      ),
      GoRoute(
        path: '/monk_signup',
        name: AppRoutes.monkSignupName,
        pageBuilder: (_, state) => const NoTransitionPage(
          key: ValueKey('mobile-auth-page'),
          child: MobileAuthScreen(
            key: ValueKey('mobile-auth-screen'),
            register: true,
            monk: true,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.optPath,
        name: AppRoutes.optName,
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return OtpVerificationScreen(
            destination: extra?['destination'] as String? ?? '',
            purpose: extra?['purpose'] as String? ?? 'VERIFY_EMAIL',
            isMonk: extra?['isMonk'] as bool? ?? false,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordPath,
        name: AppRoutes.forgotPasswordName,
        builder: (_, state) => const ForgotPasswordPhoneScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPasswordPath,
        name: AppRoutes.resetPasswordName,
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ForgotPasswordResetScreen(
            email: extra?['email'] as String?,
            otp: extra?['otp'] as String?,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.changePasswordPath,
        name: AppRoutes.changePasswordName,
        builder: (_, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/',
        name: AppRoutes.homeName,
        redirect: (_, state) => '/calendar',
      ),
      ShellRoute(
        builder: (_, state, child) {
          final loc = state.matchedLocation;
          final tab = loc.startsWith('/') ? loc.substring(1) : loc;
          return HomeScreen(key: const ValueKey('mobile-shell'), tab: tab);
        },
        routes: [
          for (final tab in [
            'calendar',
            'donations',
            'monasteries',
            'notifications',
            'profile',
          ])
            GoRoute(
              path: '/$tab',
              pageBuilder: (_, state) =>
                  const NoTransitionPage(child: SizedBox.shrink()),
            ),
        ],
      ),
    ],
  );
  void dispose() {
    _refreshNotifier.dispose();
    router.dispose();
  }
}
