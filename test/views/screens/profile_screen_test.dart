import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:project/views/screens/profile_screen.dart';
import 'package:project/view_models/profiel_view_model.dart';
import 'package:project/view_models/auth_view_model.dart';
import 'package:project/data/repositories/auth_repository.dart';
import 'package:project/data/repositories/fakes/fake_profile_repository.dart';

// Create a mock AuthRepository so we don't need real Firebase Auth in our widget test
class MockAuthRepository implements AuthRepository {
  @override
  User? get currentUser => null;
  @override
  Future<void> signIn(String email, String password) async {}
  @override
  Future<void> createAccount(String name, String email, String password) async {}
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('ProfileScreen shows loading indicator when fetching profile', (WidgetTester tester) async {
    // 1. Setup the ViewModels using our Mock
    final fakeAuth = AuthViewModel(
  MockAuthRepository(),
  ({
    required String? firebaseUid,
    required String nickname,
  }) async => 'test-player-id',
);
    final fakeProfile = ProfileViewModel(FakeProfileRepository());

    // 2. Build the widget tree
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthViewModel>.value(value: fakeAuth),
          ChangeNotifierProvider<ProfileViewModel>.value(value: fakeProfile),
        ],
        child: const MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );

    // After first frame, post frame callback runs and sets isLoading to true
    await tester.pump();

    // 3. Verify that a CircularProgressIndicator is shown
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Let the animations/timers finish
    await tester.pumpAndSettle();
  });
}