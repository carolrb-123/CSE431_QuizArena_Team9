
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/api_config.dart';
import 'core/router/app_router.dart';

import 'data/local/database_helper.dart';
import 'data/local/play_history_source.dart';
import 'data/local/trivia_local_data_source.dart';

import 'data/remote/dio_client.dart';
import 'data/remote/trivia_api_service.dart';

import 'data/repositories/auth_repository.dart';
import 'data/repositories/firestore_challenge_repository.dart';
import 'data/repositories/firestore_pack_repository.dart';
import 'data/repositories/firestore_play_history_repository.dart';
import 'data/repositories/firestore_profile_repository.dart';
import 'data/repositories/home_repository.dart';
import 'data/repositories/sqlite_game_repository.dart';
import 'data/repositories/trivia_repository.dart';

import 'firebase_options.dart';

import 'services/notification_service.dart';
import 'services/voice_service.dart';

import 'view_models/auth_view_model.dart';
import 'view_models/challenge_view_model.dart';
import 'view_models/game_view_model.dart';
import 'view_models/home_view_model.dart';
import 'view_models/leaderboard_view_model.dart';
import 'view_models/notification_view_model.dart';
import 'view_models/pack_view_model.dart';
import 'view_models/profiel_view_model.dart';
import 'view_models/settings_view_model.dart';
import 'view_models/voice_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize encrypted local database.
  final databaseHelper = DatabaseHelper();
  await databaseHelper.initialize();

  // Initialize Firebase.
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  final preferences = await SharedPreferences.getInstance();

  final firestore = FirebaseFirestore.instance;
  final profileRepo = FirestoreProfileRepository(firestore: firestore);

  // Authentication.
  final auth = AuthViewModel(
    AuthRepository(FirebaseAuth.instance, profileRepo.createProfileIfMissing),
  );
  auth.initialize();

  // Settings.
  final settingsVm = SettingsViewModel(preferences)..load();

  // Notifications and voice.
  final notificationVm = NotificationViewModel(
    NotificationService(),
    settingsVm,
  );

  final voiceVm = VoiceViewModel(
    VoiceService(),
    settingsVm,
  );

  // Home and play history.
  final homeVm = HomeViewModel(
    HomeRepositoryImpl(
      SqlitePlayHistorySource(
        () async => databaseHelper.database,
      ),
      cloudHistory: FirestorePlayHistoryRepository(
        firestore: firestore,
      ),
    ),
    notificationVm,
  );

  // Resolve the current Firebase user to a real local SQLite player.
  final firebaseUser = FirebaseAuth.instance.currentUser;
  final firebaseUid = firebaseUser?.uid;

  String localPlayerId;

  if (firebaseUid != null) {
    final existingPlayer = await databaseHelper.database.query(
      'players',
      where: 'firebase_uid = ?',
      whereArgs: [firebaseUid],
      limit: 1,
    );

    if (existingPlayer.isNotEmpty) {
      localPlayerId = existingPlayer.first['player_id'] as String;
    } else {
      localPlayerId = firebaseUid;

      await databaseHelper.insertPlayer(
        playerId: localPlayerId,
        nickname: firebaseUser?.displayName?.trim().isNotEmpty == true
    ? firebaseUser!.displayName!.trim()
    : 'Player',
        firebaseUid: firebaseUid,
      );
    }
  } else {
    const guestId = 'guest';

    final existingGuest = await databaseHelper.database.query(
      'players',
      where: 'player_id = ?',
      whereArgs: [guestId],
      limit: 1,
    );

    if (existingGuest.isEmpty) {
      await databaseHelper.insertPlayer(
        playerId: guestId,
        nickname: 'Guest',
      );
    }

    localPlayerId = guestId;
  }

  // Trivia API and SQLite cache.
  final dio = createTriviaDio(
    ApiConfig.fromEnvironment(),
  );

  final triviaRepo = TriviaRepository(
    api: TriviaApiService(dio),
    local: SqliteTriviaLocalDataSource(
      () async => databaseHelper.database,
    ),
    currentPlayerId: () => localPlayerId,
  );

  // Real Firestore repositories.
  final packRepo = FirestorePackRepository(
    firestore: firestore,
  );

  final challengeRepo = FirestoreChallengeRepository(
    firestore: firestore,
  );

  // Real SQLite gameplay repository.
  // Questions come from TriviaRepository.
  // Custom packs come from FirestorePackRepository.
  // Matches, players, and answers are saved in SQLCipher SQLite.
  final gameRepo = SqliteGameRepository(
    databaseHelper: databaseHelper,
    triviaRepository: triviaRepo,
    packRepository: packRepo,
    auth: FirebaseAuth.instance,
  );

  // Application providers.
  runApp(
    MultiProvider(
      providers: [
        Provider<TriviaRepository>.value(
          value: triviaRepo,
        ),

        ChangeNotifierProvider.value(
          value: auth,
        ),

        ChangeNotifierProvider.value(
          value: settingsVm,
        ),

        ChangeNotifierProvider.value(
          value: voiceVm,
        ),

        ChangeNotifierProvider.value(
          value: notificationVm,
        ),

        ChangeNotifierProvider.value(
          value: homeVm,
        ),

        ChangeNotifierProvider(
          create: (_) => GameViewModel(gameRepo),
        ),

        ChangeNotifierProvider(
          create: (_) => ChallengeViewModel(challengeRepo),
        ),

        ChangeNotifierProvider(
          create: (_) => LeaderboardViewModel(profileRepo),
        ),

        ChangeNotifierProvider(
          create: (_) => ProfileViewModel(profileRepo),
        ),

        ChangeNotifierProvider(
          create: (_) => PackViewModel(packRepo),
        ),
      ],
      child: QuizArenaApp(
        router: AppRouter.create(auth),
      ),
    ),
  );

  // Initialize notifications after the first frame.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(notificationVm.init());
  });
}
