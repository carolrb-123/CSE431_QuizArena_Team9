
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/router/app_router.dart';
import 'data/repositories/auth_repository.dart';
import 'firebase_options.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/settings_view_model.dart';
import 'view_models/game_view_model.dart';
import 'view_models/challenge_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final existingApps = Firebase.apps;

    debugPrint('FIREBASE APPS BEFORE INIT: ${existingApps.length}');

    for (final app in existingApps) {
      debugPrint('EXISTING FIREBASE APP: ${app.name}');
    }

    if (existingApps.isEmpty) {
      debugPrint('INITIALIZING FIREBASE NOW...');

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } else {
      debugPrint('FIREBASE ALREADY INITIALIZED.');
    }

    debugPrint('FIREBASE APPS AFTER INIT: ${Firebase.apps.length}');
  } catch (e, stack) {
    debugPrint('FIREBASE INITIALIZATION FAILED: $e');
    debugPrintStack(stackTrace: stack);
  }

  final preferences = await SharedPreferences.getInstance();

  final auth = AuthViewModel(
    AuthRepository(FirebaseAuth.instance),
  );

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
          create: (_) => GameViewModel(),
        ),
        ChangeNotifierProvider(
          create: (_) => ChallengeViewModel(),
        ),
      ],
      child: QuizArenaApp(
        router: AppRouter.create(auth),
      ),
    ),
  );
}
