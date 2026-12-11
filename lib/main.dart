import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/router/app_router.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/fakes/fake_profile_repository.dart';
import 'data/repositories/fakes/fake_pack_repository.dart';
import 'firebase_options.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/settings_view_model.dart';
import 'view_models/game_view_model.dart';
import 'view_models/challenge_view_model.dart';
import 'view_models/leaderboard_view_model.dart';
import 'view_models/profiel_view_model.dart';
import 'view_models/pack_view_model.dart';
import 'data/repositories/fakes/fake_game_repository.dart';
import 'data/repositories/fakes/fake_challenge_repository.dart';
import 'data/local/database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final databaseHelper = DatabaseHelper();
  await databaseHelper.initialize();

  runApp(const MyApp());
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('Firebase already initialized: $e');
  }

  final preferences = await SharedPreferences.getInstance();

  final auth = AuthViewModel(AuthRepository(FirebaseAuth.instance));
  auth.initialize();


  // Milestone 1 Fake Repositories
  final fakeProfileRepo = FakeProfileRepository();
  final fakePackRepo = FakePackRepository();
  final fakeGameRepo = FakeGameRepository(fakePackRepo);
  final fakeChallengeRepo = FakeChallengeRepository();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(
          value: auth,
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsViewModel(preferences)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => GameViewModel(fakeGameRepo),
        ),
        ChangeNotifierProvider(
          create: (_) => ChallengeViewModel(fakeChallengeRepo),
        ),
        ChangeNotifierProvider(
          create: (_) => LeaderboardViewModel(fakeProfileRepo),
      ),
        ChangeNotifierProvider(
          create: (_) => ProfileViewModel(fakeProfileRepo),
        ),
        ChangeNotifierProvider(
          create: (_) => PackViewModel(fakePackRepo),
        ),
      ],
      child: QuizArenaApp(
        router: AppRouter.create(auth),
      ),
    ),
  );
}