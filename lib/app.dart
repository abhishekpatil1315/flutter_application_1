import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'screens/account_screens.dart';
import 'screens/achievement_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screens.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      pageBuilder: (context, state) =>
          _transitionPage(state, const SplashScreen()),
    ),
    GoRoute(
      path: '/welcome',
      pageBuilder: (context, state) =>
          _transitionPage(state, const WelcomeScreen()),
    ),
    GoRoute(
      path: '/access',
      pageBuilder: (context, state) => _transitionPage(
        state,
        AccessScreen(startInSignIn: state.uri.queryParameters['mode'] == 'signin'),
      ),
    ),
    GoRoute(
      path: '/verify',
      pageBuilder: (context, state) =>
          _transitionPage(state, VerifyEmailScreen(email: state.extra as String?)),
    ),
    GoRoute(
      path: '/profile-setup',
      pageBuilder: (context, state) =>
          _transitionPage(state, const ProfileSetupScreen()),
    ),
    GoRoute(
      path: '/ready',
      pageBuilder: (context, state) => _transitionPage(state, const ReadyScreen()),
    ),
    GoRoute(
      path: '/profiles',
      pageBuilder: (context, state) =>
          _transitionPage(state, const ProfileSelectorScreen()),
    ),
    GoRoute(
      path: '/home',
      pageBuilder: (context, state) => _transitionPage(state, const HomeScreen()),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => _transitionPage(state, const SettingsTab()),
    ),
    GoRoute(
      path: '/profile',
      pageBuilder: (context, state) => _transitionPage(state, const ProfileTab()),
    ),
    GoRoute(
      path: '/achievements',
      pageBuilder: (context, state) =>
          _transitionPage(state, const AchievementScreen()),
    ),
  ],
);

CustomTransitionPage<void> _transitionPage(
  GoRouterState state,
  Widget child,
) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 240),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curvedAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.025, 0),
          end: Offset.zero,
        ).animate(curvedAnimation),
        child: child,
      ),
    );
  },
);

class MathQuestApp extends StatelessWidget {
  const MathQuestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MathQuest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
