import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:project/app.dart';
import 'package:project/core/theme/app_theme.dart';
import 'package:project/views/screens/splash_screen.dart';

void main() {
  test('QuizArenaApp can be instantiated', () {
    final router = GoRouter(routes: []);
    final app = QuizArenaApp(router: router);
    expect(app.router, equals(router));
  });

  testWidgets('splash shows the app logo and loading indicator', (
      tester,
      ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const SplashScreen()),
    );

    expect(find.byIcon(Icons.quiz_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}