import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/resource_tab.dart';
import 'package:workspace/l10n/app_localizations.dart';

import 'test_app.dart';

void main() {
  testWidgets('resource tab creates and parses typed fields', (tester) async {
    final created = <Map<String, dynamic>>[];

    await tester.pumpWidget(
      buildTestApp(
        ResourceTab(
          title: 'Resource',
          titleKey: 'name',
          fields: const [
            FieldSpec(key: 'name', label: 'Name'),
            FieldSpec(key: 'amount', label: 'Amount', type: FieldType.number),
            FieldSpec(key: 'active', label: 'Active', type: FieldType.boolean),
            FieldSpec(key: 'meta', label: 'Meta', type: FieldType.json),
            FieldSpec(key: 'date', label: 'Date', type: FieldType.date),
            FieldSpec(key: 'notes', label: 'Notes', multiline: true),
          ],
          loadItems: () async => <Map<String, dynamic>>[],
          createItem: (payload) async {
            created.add(payload);
            return payload;
          },
          getItem: (id) async => {},
          updateItem: (id, payload) async => payload,
          deleteItem: (id) async => {'deleted': true},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Item');
    await tester.enterText(find.byType(TextField).at(1), '12.5');
    await tester.tap(find.byType(SwitchListTile));
    await tester.enterText(find.byType(TextField).at(2), '{"foo": "bar"}');
    await tester.enterText(find.byType(TextField).at(3), '2026-01-01');
    await tester.enterText(find.byType(TextField).at(4), 'Some notes');

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.save')));
    await tester.pumpAndSettle();

    expect(created.isNotEmpty, isTrue);
    expect(created.first['amount'], 12.5);
    expect(created.first['active'], isTrue);
    expect(created.first['meta'], isA<Map<String, dynamic>>());
    expect(created.first['date'], '2026-01-01');
    expect(created.first['notes'], 'Some notes');
  });

  testWidgets('resource tab handles load error', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        ResourceTab(
          title: 'Resource',
          titleKey: 'name',
          fields: const [FieldSpec(key: 'name', label: 'Name')],
          loadItems: () async => throw Exception('load failed'),
          createItem: (payload) async => payload,
          getItem: (id) async => {},
          updateItem: (id, payload) async => payload,
          deleteItem: (id) async => {'deleted': true},
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.textContaining('load failed'), findsOneWidget);
  });

  testWidgets('resource tab parses json field fallbacks', (tester) async {
    final created = <Map<String, dynamic>>[];

    await tester.pumpWidget(
      buildTestApp(
        ResourceTab(
          title: 'Resource',
          titleKey: 'name',
          fields: const [FieldSpec(key: 'meta', label: 'Meta', type: FieldType.json)],
          loadItems: () async => <Map<String, dynamic>>[],
          createItem: (payload) async {
            created.add(payload);
            return payload;
          },
          getItem: (id) async => {},
          updateItem: (id, payload) async => payload,
          deleteItem: (id) async => {'deleted': true},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '{bad json');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    expect(created.first['meta'], isA<List<dynamic>>());
    expect(created.last['meta'], '{bad json');
  });

  testWidgets('resource tab edit uses typed initial values', (tester) async {
    var updated = false;
    final initial = {
      'id': 1,
      'name': 'Item',
      'amount': 5,
      'active': '1',
      'meta': Object(),
      'date': DateTime(2026, 1, 2),
    };

    await tester.pumpWidget(
      buildTestApp(
        ResourceTab(
          title: 'Resource',
          titleKey: 'name',
          fields: const [
            FieldSpec(key: 'name', label: 'Name'),
            FieldSpec(key: 'amount', label: 'Amount', type: FieldType.number),
            FieldSpec(key: 'active', label: 'Active', type: FieldType.boolean),
            FieldSpec(key: 'meta', label: 'Meta', type: FieldType.json),
            FieldSpec(key: 'date', label: 'Date', type: FieldType.date),
          ],
          loadItems: () async => [initial],
          createItem: (payload) async => payload,
          getItem: (id) async => initial,
          updateItem: (id, payload) async {
            updated = true;
            return payload;
          },
          deleteItem: (id) async => {'deleted': true},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    expect(updated, isTrue);
  });
}
