import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/screens/home_shell.dart';
import 'package:workspace/models/user_session.dart';
import 'package:workspace/l10n/language_controller.dart';
import 'package:workspace/theme/theme_controller.dart';

import 'fake_api_client.dart';
import 'test_app.dart';

void main() {
  testWidgets('home shell switches between destinations', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(500, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;

    final session = UserSession(
      token: 'token',
      userId: 1,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com',
    );

    final api = FakeApiClient(plantations: [], timeline: []);

    await tester.pumpWidget(
      buildTestApp(
        HomeShell(
          session: session,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
          apiOverride: api,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Plantations'), findsOneWidget);

    await tester.tap(find.textContaining('Timeline'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Timeline'), findsWidgets);

    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });
  });
}
