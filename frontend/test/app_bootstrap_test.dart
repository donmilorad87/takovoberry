import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workspace/app.dart';
import 'package:workspace/l10n/language_controller.dart';
import 'package:workspace/models/user_session.dart';
import 'package:workspace/screens/login_screen.dart';
import 'package:workspace/screens/home_shell.dart';
import 'package:workspace/screens/server_screen.dart';
import 'package:workspace/theme/theme_controller.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    dotenv.loadFromString(envString: 'base_url=http://example.com');
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('app bootstrap asks for a server on first run', (tester) async {
    final secure = SecureStorageMock();
    secure.install();

    await tester.pumpWidget(
      TakovoBerryApp(themeController: ThemeController(), languageController: LanguageController()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ServerScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'https://chosen.example.com');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('takovoberry_server_url'), 'https://chosen.example.com');
    secure.dispose();
  });

  testWidgets('login shows the stored server and can edit it', (tester) async {
    SharedPreferences.setMockInitialValues({'takovoberry_server_url': 'https://stored.example.com'});
    final secure = SecureStorageMock();
    secure.install();

    await tester.pumpWidget(
      TakovoBerryApp(themeController: ThemeController(), languageController: LanguageController()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining('https://stored.example.com'), findsOneWidget);

    await tester.tap(find.byKey(const Key('login-edit-server')));
    await tester.pumpAndSettle();

    expect(find.byType(ServerScreen), findsOneWidget);
    secure.dispose();
  });

  testWidgets('app bootstrap shows login when session missing', (tester) async {
    SharedPreferences.setMockInitialValues({'takovoberry_server_url': 'http://example.com'});
    final secure = SecureStorageMock();
    secure.install();
    final theme = ThemeController();
    final language = LanguageController();

    await tester.pumpWidget(
      TakovoBerryApp(themeController: theme, languageController: language),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    secure.dispose();
  });

  testWidgets('app bootstrap shows home when session exists', (tester) async {
    final secure = SecureStorageMock();
    secure.install();

    final session = UserSession(
      token: 'token',
      userId: 1,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com/wp-json/blueberry/v1',
    );
    secure.setValue('takovoberry_session', session.toJson());

    final theme = ThemeController();
    final language = LanguageController();

    await tester.pumpWidget(
      TakovoBerryApp(themeController: theme, languageController: language),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeShell), findsOneWidget);
    secure.dispose();
  });
}
