import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/email_prompt.dart';
import 'package:workspace/l10n/app_localizations.dart';
import 'test_app.dart';

void main() {
  testWidgets('email prompt validates input', (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        Builder(
          builder: (context) {
            return Center(
              child: ElevatedButton(
                onPressed: () async {
                  await showEmailPrompt(context);
                },
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    expect(find.text(t.tr('email.title')), findsOneWidget);
    expect(find.text(t.tr('email.recipient')), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'invalid');
    await tester.tap(find.text(t.tr('action.send')));
    await tester.pumpAndSettle();
    expect(find.text(t.tr('email.invalid')), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.tap(find.text(t.tr('action.send')));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('email prompt returns optional fields', (WidgetTester tester) async {
    final result = ValueNotifier<EmailPromptResult?>(null);

    await tester.pumpWidget(
      buildTestApp(
        Builder(
          builder: (context) {
            return Center(
              child: ElevatedButton(
                onPressed: () async {
                  result.value = await showEmailPrompt(context);
                },
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'Recipient');
    await tester.enterText(find.byType(TextField).at(2), 'Custom subject');
    await tester.enterText(find.byType(TextField).at(3), 'Custom body');

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.send')));
    await tester.pumpAndSettle();

    expect(result.value, isNotNull);
    expect(result.value?.email, 'user@example.com');
    expect(result.value?.name, 'Recipient');
    expect(result.value?.subject, 'Custom subject');
    expect(result.value?.body, 'Custom body');
  });
}
