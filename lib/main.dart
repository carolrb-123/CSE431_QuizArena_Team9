import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:project/data/local/play_history_source.dart';
import 'package:project/data/repositories/firestore_play_history_repository.dart';
import 'package:project/data/repositories/home_repository.dart';
import 'package:project/services/notification_service.dart';
import 'package:project/services/voice_service.dart';
import 'package:project/view_models/home_view_model.dart';
import 'package:project/view_models/notification_view_model.dart';
import 'package:project/view_models/voice_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common/sqflite.dart';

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
import 'core/config/api_config.dart';
import 'data/remote/dio_client.dart';
import 'data/remote/trivia_api_service.dart';
import 'data/local/trivia_local_data_source.dart';
import 'data/repositories/trivia_repository.dart';
import 'models/game_models.dart';
import 'dart:async';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final databaseHelper = DatabaseHelper();
  await databaseHelper.initialize();

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('Firebase init failed: $e');
  }

  final preferences = await SharedPreferences.getInstance();

  final auth = AuthViewModel(AuthRepository(FirebaseAuth.instance));
  auth.initialize();

  final settingsVm = SettingsViewModel(preferences)..load();
  final notificationVm = NotificationViewModel(NotificationService(), settingsVm);
  final voiceVm = VoiceViewModel(VoiceService(), settingsVm);
  final homeVm = HomeViewModel(
    HomeRepositoryImpl(
      SqlitePlayHistorySource(
        () async => databaseHelper.database,
      ),
      cloudHistory: FirestorePlayHistoryRepository(
        firestore: FirebaseFirestore.instance,
      ),
    ),
    notificationVm,
  );


  final dio = createTriviaDio(ApiConfig.fromEnvironment());
  final triviaRepo = TriviaRepository(
    api: TriviaApiService(dio),
    local: SqliteTriviaLocalDataSource(() async => databaseHelper.database),
    currentPlayerId: () => FirebaseAuth.instance.currentUser?.uid ?? 'guest',
  );


  // Milestone 1 Fake Repositories
  final fakeProfileRepo = FakeProfileRepository();
  final fakePackRepo = FakePackRepository();
  final fakeGameRepo = FakeGameRepository(fakePackRepo);
  final fakeChallengeRepo = FakeChallengeRepository();

  runApp(
    MultiProvider(
      providers: [
        Provider<TriviaRepository>.value(value: triviaRepo),
        ChangeNotifierProvider.value(
          value: auth,
        ),
        ChangeNotifierProvider.value(value: settingsVm),
        ChangeNotifierProvider.value(value: voiceVm),
        ChangeNotifierProvider.value(value: notificationVm),
        ChangeNotifierProvider.value(value: homeVm),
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

  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(notificationVm.init());
  });
}
