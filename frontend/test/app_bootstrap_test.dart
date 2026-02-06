import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workspace/app.dart';
import 'package:workspace/l10n/language_controller.dart';
import 'package:workspace/models/user_session.dart';
import 'package:workspace/screens/login_screen.dart';
import 'package:workspace/screens/home_shell.dart';
import 'package:workspace/theme/theme_controller.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    dotenv.testLoad(fileInput: 'base_url=http://example.com');
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('app bootstrap shows login when session missing', (tester) async {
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
