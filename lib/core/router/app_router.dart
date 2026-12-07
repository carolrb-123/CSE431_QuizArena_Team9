import 'package:go_router/go_router.dart';

import '../../view_models/auth_view_model.dart';
import '../../views/screens/forgot_password_screen.dart';
import '../../views/screens/home_screen.dart';
import '../../views/screens/login_screen.dart';
import '../../views/screens/register_screen.dart';
import '../../views/screens/settings_screen.dart';

import '../../views/screens/leaderboards_screen.dart';
import '../../views/screens/profile_screen.dart';
import '../../views/screens/question_packs_screen.dart';

import '../../views/screens/splash_screen.dart';
import 'package:go_router/go_router.dart';

import '../../view_models/auth_view_model.dart';
import '../../views/screens/forgot_password_screen.dart';
import '../../views/screens/home_screen.dart';
import '../../views/screens/login_screen.dart';
import '../../views/screens/register_screen.dart';
import '../../views/screens/settings_screen.dart';
import '../../views/screens/splash_screen.dart';
import '../../views/screens/leaderboards_screen.dart';
import '../../views/screens/profile_screen.dart';
import '../../views/screens/question_packs_screen.dart';

class AppRouter {
  static GoRouter create(AuthViewModel auth) => GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isAuthPage = {
        '/login',
        '/register',
        '/forgot-password',
      }.contains(location);
      final isSignedIn = auth.user != null || auth.isGuest;

      if (!auth.isReady) return location == '/splash' ? null : '/splash';
      if (!isSignedIn) return isAuthPage ? null : '/login';
      if (isAuthPage || location == '/splash') return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/leaderboards',
        builder: (context, state) => const LeaderboardsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/packs',
        builder: (context, state) => const QuestionPacksScreen(),
      ),
    ],
  );
}