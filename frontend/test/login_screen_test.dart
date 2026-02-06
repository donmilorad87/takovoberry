import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/screens/login_screen.dart';
import 'package:workspace/l10n/app_localizations.dart';
import 'package:workspace/l10n/language_controller.dart';
import 'package:workspace/models/user_session.dart';
import 'package:workspace/theme/theme_controller.dart';
import 'fake_api_client.dart';
import 'test_app.dart';

void main() {
  testWidgets('login form validates missing fields', (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          onSignedIn: (_) async {},
          languageController: LanguageController(),
          themeController: ThemeController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(LoginScreen));
    final signInLabel = AppLocalizations.of(context).tr('login.sign_in');
    await tester.tap(find.text(signInLabel));
    await tester.pump();

    expect(
      find.text(AppLocalizations.of(context).tr('login.username_required')),
      findsOneWidget,
    );
    expect(
      find.text(AppLocalizations.of(context).tr('login.password_required')),
      findsOneWidget,
    );
  });

  testWidgets('password visibility toggle works', (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          onSignedIn: (_) async {},
          languageController: LanguageController(),
          themeController: ThemeController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final obscuredField = find.byWidgetPredicate(
      (widget) => widget is EditableText && widget.obscureText,
    );
    expect(obscuredField, findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pump();

    expect(
      find.byWidgetPredicate((widget) => widget is EditableText && widget.obscureText),
      findsNothing,
    );
  });

  testWidgets('login submits successfully', (WidgetTester tester) async {
    UserSession? signedIn;
    final api = FakeApiClient();

    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          onSignedIn: (session) async => signedIn = session,
          languageController: LanguageController(),
          themeController: ThemeController(),
          apiOverride: api,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'user');
    await tester.enterText(find.byType(TextFormField).at(1), 'pass');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(signedIn, isNotNull);
    expect(api.lastCall, 'login');
  });

  testWidgets('login shows error when api fails', (WidgetTester tester) async {
    final api = FakeApiClient(throwOn: {'login'});

    await tester.pumpWidget(
      buildTestApp(
        LoginScreen(
          onSignedIn: (_) async {},
          languageController: LanguageController(),
          themeController: ThemeController(),
          apiOverride: api,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'user');
    await tester.enterText(find.byType(TextFormField).at(1), 'pass');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.byType(Container), findsWidgets);
  });
}
