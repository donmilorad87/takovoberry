import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/screens/timeline_screen.dart';
import 'package:workspace/l10n/app_localizations.dart';
import 'package:workspace/widgets/media_preview.dart';

import 'fake_api_client.dart';
import 'test_app.dart';

void main() {
  testWidgets('timeline shows send email after selecting event', (WidgetTester tester) async {
    final api = FakeApiClient(
      plantations: [
        {'id': 1, 'name': 'North Field'},
      ],
      timeline: [
        {
          'id': 10,
          'type': 'visit',
          'date': '2026-01-05',
          'payload': {'phenophase': 'Bud break'},
        },
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        TimelineScreen(api: api),
      ),
    );

    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'North');
    await tester.pumpAndSettle();
    await tester.tap(find.text('North Field').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();

    final context = tester.element(find.byType(TimelineScreen));
    final sendLabel = AppLocalizations.of(context).tr('email.send');
    expect(find.textContaining(sendLabel), findsOneWidget);
  });

  testWidgets('timeline opens visit details dialog', (WidgetTester tester) async {
    final api = FakeApiClient(
      plantations: [
        {'id': 1, 'name': 'North Field'},
      ],
      timeline: [
        {
          'id': 10,
          'type': 'visit',
          'date': '2026-01-05',
          'payload': {
            'phenophase': 'Bud break',
            'todo': [
              {'name': 'Prune', 'mark': 'done', 'comment': 'ok'}
            ],
          },
        },
      ],
    );

    await tester.pumpWidget(buildTestApp(TimelineScreen(api: api)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'North');
    await tester.pumpAndSettle();
    await tester.tap(find.text('North Field').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Prune'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
  });

  testWidgets('timeline opens pdf preview for analysis event', (WidgetTester tester) async {
    pdfViewerBuilderOverride = (url, controller) => const Text('PDF preview');
    final api = FakeApiClient(
      plantations: [
        {'id': 1, 'name': 'North Field'},
      ],
      timeline: [
        {
          'id': 11,
          'type': 'water_analysis',
          'date': '2026-01-05',
          'payload': {
            'url': 'https://example.com/report.pdf',
          },
        },
      ],
    );

    await tester.pumpWidget(buildTestApp(TimelineScreen(api: api)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'North');
    await tester.pumpAndSettle();
    await tester.tap(find.text('North Field').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(find.text('PDF preview'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    pdfViewerBuilderOverride = null;
  });
}
