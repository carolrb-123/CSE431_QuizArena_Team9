import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:project/views/screens/leaderboards_screen.dart';
import 'package:project/view_models/leaderboard_view_model.dart';
import 'package:project/data/repositories/fakes/fake_profile_repository.dart';

void main() {
  testWidgets('LeaderboardsScreen renders Global and Weekly tabs', (WidgetTester tester) async {
    final fakeLeaderboard = LeaderboardViewModel(FakeProfileRepository());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LeaderboardViewModel>.value(value: fakeLeaderboard),
        ],
        child: const MaterialApp(
          home: LeaderboardsScreen(),
        ),
      ),
    );

    // Since Leaderboard fetches data in initState, we need to pump to allow Future to resolve
    await tester.pumpAndSettle();

    // Verify TabBar exists
    expect(find.byType(TabBar), findsOneWidget);

    // Verify the Tab text labels exist
    expect(find.text('Global'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
  });
}