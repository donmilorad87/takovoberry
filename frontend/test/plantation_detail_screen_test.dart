import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/screens/plantation_detail_screen.dart';
import 'package:workspace/l10n/language_controller.dart';
import 'package:workspace/theme/theme_controller.dart';

import 'fake_api_client.dart';
import 'test_app.dart';

void main() {
  testWidgets('plantation detail shows error on load failure', (tester) async {
    final api = FakeApiClient(throwOn: {'getPlantation'});

    await tester.pumpWidget(
      buildTestApp(
        PlantationDetailScreen(
          api: api,
          plantationId: 1,
          onLogout: () async {},
          onUpdated: (_) {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.textContaining('getPlantation failed'), findsOneWidget);
  });

  testWidgets('plantation detail updates selected todos', (tester) async {
    final api = FakeApiClient(
      plantations: [
        {
          'id': 1,
          'name': 'Field',
          'todo_list': jsonEncode([1]),
        }
      ],
      todos: [
        {'id': 1, 'name': 'Prune'},
        {'id': 2, 'name': 'Irrigate'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationDetailScreen(
          api: api,
          plantationId: 1,
          onLogout: () async {},
          onUpdated: (_) {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();

    expect(api.lastCall, 'updatePlantation');
    expect(api.lastPayload?['todo_list'], isA<List<dynamic>>());
  });
}
