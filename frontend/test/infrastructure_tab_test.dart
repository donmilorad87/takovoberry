import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/infrastructure_tab.dart';
import 'package:workspace/l10n/app_localizations.dart';

import 'fake_api_client.dart';
import 'test_app.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('infrastructure tab disables email when empty', (WidgetTester tester) async {
    final api = FakeApiClient(infrastructure: []);

    await tester.pumpWidget(
      buildTestApp(
        InfrastructureTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
        ),
      ),
    );

    await tester.pumpAndSettle();

    final sendButton = find.byKey(const ValueKey('infrastructure-send-email'));
    expect(sendButton, findsOneWidget);
    expect(tester.widget<FilledButton>(sendButton).onPressed, isNull);
  });

  testWidgets('infrastructure tab opens email prompt', (WidgetTester tester) async {
    final api = FakeApiClient(
      infrastructure: [
        {'id': 1, 'name': 'Drip line', 'quantity': 100, 'image': ''},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        InfrastructureTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
        ),
      ),
    );

    await tester.pumpAndSettle();

    final context = tester.element(find.byType(InfrastructureTab));
    await tester.tap(find.byKey(const ValueKey('infrastructure-send-email')));
    await tester.pumpAndSettle();

    final title = AppLocalizations.of(context).tr(
      'email.send_title',
      params: {'title': AppLocalizations.of(context).tr('nav.infrastructure')},
    );
    expect(find.text(title), findsOneWidget);
    await tester.tap(find.text(AppLocalizations.of(context).tr('action.cancel')));
    await tester.pumpAndSettle();
  });

  testWidgets('infrastructure tab creates item with uploaded image', (WidgetTester tester) async {
    final api = FakeApiClient(infrastructure: []);
    installFilePicker(
      buildFilePickerResult('photo.png', Uint8List.fromList([1, 2, 3])),
    );

    await tester.pumpWidget(
      buildTestApp(
        InfrastructureTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Pump');
    await tester.enterText(find.byType(TextField).at(1), '2');
    await tester.tap(find.byIcon(Icons.photo_library));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_camera));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.save')));
    await tester.pumpAndSettle();

    expect(api.lastCall, 'createInfrastructure');
    expect(api.lastPayload?['name'], 'Pump');
    expect(api.lastPayload?['image'], api.uploadUrl);
  });

  testWidgets('infrastructure tab uses image picker on mobile', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final api = FakeApiClient(infrastructure: []);
    installImagePicker(buildXFile('photo.png', Uint8List.fromList([1, 2, 3])));

    await tester.pumpWidget(
      buildTestApp(
        InfrastructureTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_library));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.save')));
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = null;
    expect(api.lastCall, 'createInfrastructure');
  });

  testWidgets('infrastructure tab edit and delete flows', (WidgetTester tester) async {
    final api = FakeApiClient(
      infrastructure: [
        {'id': 1, 'name': 'Pump', 'quantity': 2, 'image': ''},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        InfrastructureTab(
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Pump Updated');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(api.lastCall, 'updateInfrastructureItem');

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(api.lastCall, 'deleteInfrastructureItem');
  });
}
