import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/l10n/app_localizations.dart';
import 'package:workspace/screens/server_screen.dart';

import 'test_app.dart';

void main() {
  String tr(WidgetTester tester, String key) =>
      AppLocalizations.of(tester.element(find.byType(ServerScreen))).tr(key);

  testWidgets('first run: no stored info, no cancel, rejects invalid url', (tester) async {
    String? saved;
    await tester.pumpWidget(buildTestApp(
      ServerScreen(initialUrl: '', onSaved: (url) async => saved = url),
    ));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_circle), findsNothing);
    expect(find.text(tr(tester, 'action.cancel')), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'ftp://nope');
    await tester.tap(find.text(tr(tester, 'action.save')));
    await tester.pump();

    expect(find.text(tr(tester, 'server.url_invalid')), findsOneWidget);
    expect(saved, isNull);
  });

  testWidgets('saves the normalized url', (tester) async {
    String? saved;
    await tester.pumpWidget(buildTestApp(
      ServerScreen(initialUrl: '', onSaved: (url) async => saved = url),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'example.com/');
    await tester.tap(find.text(tr(tester, 'action.save')));
    await tester.pumpAndSettle();

    expect(saved, 'https://example.com');
  });

  testWidgets('editing: shows stored url, prefills it and can cancel', (tester) async {
    var cancelled = false;
    await tester.pumpWidget(buildTestApp(
      ServerScreen(
        initialUrl: 'https://stored.example.com',
        storedUrl: 'https://stored.example.com',
        onSaved: (_) async {},
        onCancel: () => cancelled = true,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.textContaining('https://stored.example.com'), findsNWidgets(2));

    await tester.tap(find.text(tr(tester, 'action.cancel')));
    expect(cancelled, isTrue);
  });
}
