import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/settings_view_model.dart';
import 'views/screens/home_screen.dart';
import 'views/screens/login_screen.dart';

class QuizArenaApp extends StatelessWidget {
  const QuizArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<SettingsViewModel>().themeMode;

    return MaterialApp(
      title: 'Quiz Arena',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: Consumer<AuthViewModel>(
        builder: (context, auth, _) =>
            auth.user == null ? const LoginScreen() : const HomeScreen(),
      ),
    );
  }
}
