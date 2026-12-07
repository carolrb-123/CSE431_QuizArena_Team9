
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'package:project/app.dart';
import 'package:project/core/router/app_router.dart';
import 'package:project/data/repositories/auth_repository.dart';
import 'package:project/firebase_options.dart';
import 'package:project/view_models/auth_view_model.dart';
import 'package:project/view_models/settings_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('QuizArena app launches', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    final preferences = await SharedPreferences.getInstance();
    final auth = AuthViewModel(AuthRepository(FirebaseAuth.instance));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(
            create: (_) => SettingsViewModel(preferences)..load(),
          ),
        ],
        child: QuizArenaApp(router: AppRouter.create(auth)),
      ),
    );

    await tester.pumpAndSettle();
  });
}
