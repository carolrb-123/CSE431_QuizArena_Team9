import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:project/views/screens/question_packs_screen.dart';
import 'package:project/view_models/pack_view_model.dart';
import 'package:project/data/repositories/fakes/fake_pack_repository.dart';
import 'package:project/view_models/auth_view_model.dart';
import 'package:project/data/repositories/auth_repository.dart';

// Create the same mock AuthRepository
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
  testWidgets('QuestionPacksScreen renders correctly and shows Create FAB', (WidgetTester tester) async {
    final fakePackViewModel = PackViewModel(FakePackRepository());
    final fakeAuth = AuthViewModel(
  MockAuthRepository(),
  ({
    required String? firebaseUid,
    required String nickname,
  }) async => 'test-player-id',
);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PackViewModel>.value(value: fakePackViewModel),
          ChangeNotifierProvider<AuthViewModel>.value(value: fakeAuth), // Added AuthViewModel Provider
        ],
        child: const MaterialApp(
          home: QuestionPacksScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify title is rendered
    expect(find.text('Question Packs'), findsOneWidget);

    // Verify the FloatingActionButton is present
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}