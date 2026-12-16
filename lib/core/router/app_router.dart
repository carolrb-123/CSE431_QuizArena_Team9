
import 'package:go_router/go_router.dart';

import '../../view_models/auth_view_model.dart';
import '../../views/screens/forgot_password_screen.dart';
import '../../views/screens/home_screen.dart';
import '../../views/screens/login_screen.dart';
import '../../views/screens/register_screen.dart';
import '../../views/screens/settings_screen.dart';
import '../../views/screens/online_players_screen.dart';
import '../../models/game_models.dart';
import '../../views/screens/game_setup_screen.dart';
import '../../views/screens/game_question_screen.dart';
import '../../views/screens/game_results_screen.dart';
import '../../views/screens/challenge_game_screen.dart';
import '../../views/screens/challenge_results_screen.dart';

import '../../views/screens/leaderboards_screen.dart';
import '../../views/screens/profile_screen.dart';
import '../../views/screens/question_packs_screen.dart';

import '../../views/screens/splash_screen.dart';
import '../../views/screens/sign_in_required_screen.dart';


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
      final isSignedIn = auth.localPlayerId != null &&
          (auth.user != null || auth.isGuest);

      if (!auth.isReady) return location == '/splash' ? null : '/splash';
      if (!isSignedIn) return isAuthPage ? null : '/login';
      if (auth.isGuest &&
          (location == '/profile' ||
              location == '/challenge' ||
              location.startsWith('/challenge/'))) {
        return '/sign-in-required';
      }
      if (!auth.isGuest && location == '/sign-in-required') return '/home';
      if (isAuthPage || location == '/splash') return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/sign-in-required',
        builder: (context, state) => const SignInRequiredScreen(),
      ),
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
       GoRoute(
            path: '/game-setup/:mode',
            builder: (context, state) => GameSetupScreen(
              mode: state.pathParameters['mode'] == 'pass-and-play'
                  ? GameMode.passAndPlay
                  : GameMode.solo,
              isDaily: state.uri.queryParameters['daily'] == 'true',
              initialCategoryId:
                  int.tryParse(state.uri.queryParameters['category'] ?? '') ??
                      1,
              initialQuestionCount:
                  int.tryParse(state.uri.queryParameters['count'] ?? '') ??
                      10,
            ),
          ),
          GoRoute(
            path: '/challenge',
            builder: (context, state) => const OnlinePlayersScreen(),
          ),
          GoRoute(
            path: '/game',
            builder: (context, state) => const GameQuestionScreen(),
          ),
          GoRoute(
            path: '/game-results',
            builder: (context, state) => const GameResultsScreen(),
          ),
          GoRoute(
            path: '/challenge/game',
            builder: (context, state) => const ChallengeGameScreen(),
          ),
          GoRoute(
            path: '/challenge/results',
            builder: (context, state) => const ChallengeResultsScreen(),
          ),
    ],
  );
}
