import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/transaction_tab.dart';
import 'fake_api_client.dart';
import 'test_app.dart';

void main() {
  testWidgets('transaction tab toggles paid state', (tester) async {
    final api = FakeApiClient(
      transactions: [
        {
          'id': 1,
          'date': '2026-01-10',
          'value': 100,
          'description': 'Fertilizer',
          'paid': false,
        }
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        TransactionTab(api: api, plantationId: 1),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    expect(api.lastCall, 'updateTransaction');
  });

  testWidgets('transaction tab shows error when toggle fails', (tester) async {
    final api = FakeApiClient(
      transactions: [
        {
          'id': 1,
          'date': '2026-01-10',
          'value': 100,
          'description': 'Fertilizer',
          'paid': false,
        }
      ],
      throwOn: {'updateTransaction'},
    );

    await tester.pumpWidget(
      buildTestApp(
        TransactionTab(api: api, plantationId: 1),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsWidgets);
  });

  testWidgets('transaction tab create/edit/delete flows', (tester) async {
    final api = FakeApiClient(
      transactions: [
        {
          'id': 1,
          'date': '2026-01-10',
          'value': 100,
          'description': 'Fertilizer',
          'paid': false,
        }
      ],
    );

    await tester.pumpWidget(
      buildTestApp(TransactionTab(api: api, plantationId: 1)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '2026-01-11');
    await tester.enterText(find.byType(TextField).at(1), '200');
    await tester.enterText(find.byType(TextField).at(2), 'Labor');
    await tester.tap(find.byType(SwitchListTile).first);
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    expect(api.lastCall, 'createTransaction');

    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    expect(api.lastCall, 'updateTransaction');

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    expect(api.lastCall, 'deleteTransaction');
  });

  testWidgets('transaction tab parses string paid value', (tester) async {
    final api = FakeApiClient(
      transactions: [
        {
          'id': 2,
          'date': '2026-01-12',
          'value': 50,
          'description': 'Fuel',
          'paid': '1',
        }
      ],
    );

    await tester.pumpWidget(
      buildTestApp(TransactionTab(api: api, plantationId: 1)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Switch), findsWidgets);
  });
}
