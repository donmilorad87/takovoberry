import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/screens/plantation_detail_screen.dart';

import 'fake_api_client.dart';
import 'test_app.dart';

void main() {
  testWidgets('todos tab handles create/edit/delete and selection', (tester) async {
    final api = FakeApiClient(
      todos: [
        {'id': 1, 'name': 'Prune'},
      ],
    );
    Set<int> selected = {1};

    await tester.pumpWidget(
      buildTestApp(
        TodosTab(
          api: api,
          selectedIds: selected,
          onSelectionChanged: (value) => selected = value,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(selected.contains(1), isFalse);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Water');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(api.lastCall, 'createTodo');

    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Prune Updated');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(api.lastCall, 'updateTodo');

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();
    expect(api.lastCall, 'deleteTodo');
  });
}
