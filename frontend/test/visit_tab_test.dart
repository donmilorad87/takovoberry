import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/visit_tab.dart';
import 'package:workspace/l10n/app_localizations.dart';

import 'fake_api_client.dart';
import 'test_app.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('visit tab shows email button after selection', (WidgetTester tester) async {
    final api = FakeApiClient(
      visits: [
        {
          'id': 1,
          'date': '2026-01-20',
          'phenophase': 'Bud break',
          'note': 'Healthy',
          'todo': [],
        },
      ],
      todos: [
        {'id': 1, 'name': 'Prune'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        VisitTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          selectedTodoIds: {1},
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.email), findsOneWidget); // row email icon
    final context = tester.element(find.byType(VisitTab));
    final sendLabel = AppLocalizations.of(context).tr('email.send');
    expect(find.textContaining(sendLabel), findsNothing);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();

    expect(find.textContaining(sendLabel), findsOneWidget);

    await tester.tap(find.textContaining(sendLabel));
    await tester.pumpAndSettle();

    final dialogTitle = AppLocalizations.of(context).tr(
      'email.send_title',
      params: {'title': AppLocalizations.of(context).tr('nav.visits')},
    );
    expect(find.text(dialogTitle), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'Recipient');
    await tester.enterText(find.byType(TextField).at(2), 'Visit summary');
    await tester.enterText(find.byType(TextField).at(3), 'Please check the attachment.');
    await tester.tap(find.text(AppLocalizations.of(context).tr('action.send')));
    await tester.pumpAndSettle();

    expect(api.lastPayload?['name'], 'Recipient');
    expect(api.lastPayload?['subject'], 'Visit summary');
    expect(api.lastPayload?['body'], 'Please check the attachment.');
  });

  testWidgets('visit tab normalizes todos and sends email', (WidgetTester tester) async {
    final api = FakeApiClient(
      visits: [
        {
          'id': 1,
          'date': '2026-01-20',
          'phenophase': 'Bud break',
          'note': 'This is a very long note that should be truncated when displayed in the list '
              'so it does not take too much space in the UI.',
          'image': 'https://example.com/visit.png',
          'todo': jsonEncode([
            {
              'name': 'Prune',
              'mark': 'done',
              'comment': 'ok',
              'image': ['https://example.com/todo.png']
            }
          ]),
        },
      ],
      todos: [
        {'id': 1, 'name': 'Prune'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        VisitTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          selectedTodoIds: {1},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('...'), findsWidgets);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();

    final context = tester.element(find.byType(VisitTab));
    final sendLabel = AppLocalizations.of(context).tr('email.send');
    await tester.tap(find.textContaining(sendLabel));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
    await tester.tap(find.text(AppLocalizations.of(context).tr('action.send')));
    await tester.pumpAndSettle();

    expect(api.lastCall, 'sendVisitsEmail');
    final todos = api.lastPayload?['visits']?[0]?['todo'] as List<dynamic>?;
    expect(todos, isNotNull);
  });

  testWidgets('visit tab handles invalid todo payload', (WidgetTester tester) async {
    final api = FakeApiClient(
      visits: [
        {
          'id': 1,
          'date': '2026-01-20',
          'phenophase': 'Bud break',
          'note': 'Healthy',
          'todo': 'not-json',
        },
      ],
      todos: [],
    );

    await tester.pumpWidget(
      buildTestApp(
        VisitTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          selectedTodoIds: const {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();

    final context = tester.element(find.byType(VisitTab));
    await tester.tap(find.textContaining(AppLocalizations.of(context).tr('email.send')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.tap(find.text(AppLocalizations.of(context).tr('action.send')));
    await tester.pumpAndSettle();

    final todos = api.lastPayload?['visits']?[0]?['todo'] as List<dynamic>?;
    expect(todos, isNotNull);
    expect(todos, isEmpty);
  });

  testWidgets('visit tab creates visit with uploaded images', (WidgetTester tester) async {
    final api = FakeApiClient(
      visits: [],
      todos: [
        {'id': 1, 'name': 'Prune'},
      ],
    );
    installFilePicker(
      buildFilePickerResult('photo.png', Uint8List.fromList([1, 2, 3])),
    );

    await tester.pumpWidget(
      buildTestApp(
        VisitTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          selectedTodoIds: {1},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_library).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_camera).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_library).last);
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.save')));
    await tester.pumpAndSettle();

    expect(api.lastCall, 'createVisit');
    expect(api.lastPayload?['todo'], isNotNull);
  });

  testWidgets('visit tab uses image picker on mobile', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final api = FakeApiClient(
      visits: [],
      todos: [
        {'id': 1, 'name': 'Prune'},
      ],
    );
    installImagePicker(buildXFile('photo.png', Uint8List.fromList([1, 2, 3])));

    await tester.pumpWidget(
      buildTestApp(
        VisitTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          selectedTodoIds: {1},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_library).first);
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.save')));
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = null;
    expect(api.lastCall, 'createVisit');
  });

  testWidgets('visit tab edit and delete flows', (WidgetTester tester) async {
    final api = FakeApiClient(
      visits: [
        {
          'id': 1,
          'date': '2026-01-20',
          'phenophase': 'Bud break',
          'note': 'Healthy',
          'todo': [],
        },
      ],
      todos: [],
    );

    await tester.pumpWidget(
      buildTestApp(
        VisitTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          selectedTodoIds: const {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(api.lastCall, 'updateVisit');

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(api.lastCall, 'deleteVisit');
  });
}
