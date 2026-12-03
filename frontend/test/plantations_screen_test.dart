import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/screens/plantations_screen.dart';
import 'package:workspace/l10n/app_localizations.dart';
import 'package:workspace/l10n/language_controller.dart';
import 'package:workspace/theme/theme_controller.dart';

import 'fake_api_client.dart';
import 'test_app.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('plantations screen loads list', (tester) async {
    final api = FakeApiClient(
      plantations: [
        {'id': 1, 'name': 'North Field', 'geo_location': '10,20'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('North Field'), findsOneWidget);
  });

  testWidgets('plantations screen copies location', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        return null;
      }
      return null;
    });

    final api = FakeApiClient(
      plantations: [
        {'id': 1, 'name': 'North Field', 'geo_location': '10,20'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.copy));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsWidgets);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('plantations screen renders narrow layout', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(500, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;

    final api = FakeApiClient(
      plantations: [
        {'id': 1, 'name': 'North Field', 'geo_location': ''},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('North Field'), findsOneWidget);

    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });
  });

  testWidgets('plantations screen creates plantation with todos', (tester) async {
    final api = FakeApiClient(
      plantations: [],
      todos: [
        {'id': 1, 'name': 'Prune'}
      ],
    );
    installFilePicker(
      buildFilePickerResult('photo.png', Uint8List.fromList([1, 2, 3])),
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'New Field');
    await tester.enterText(find.byType(TextField).at(1), '10,20');
    await tester.enterText(find.byType(TextField).at(2), '2');
    await tester.enterText(find.byType(TextField).at(3), 'Blueberry');
    await tester.enterText(find.byType(TextField).at(4), 'Owner');

    await tester.tap(find.byIcon(Icons.photo_library));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_camera));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.checklist));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CheckboxListTile).first);
    final dialogContext = tester.element(find.byType(SimpleDialog));
    await tester.tap(find.text(AppLocalizations.of(dialogContext).tr('action.apply')));
    await tester.pumpAndSettle();

    final formContext = tester.element(find.byType(AlertDialog));
    await tester.tap(find.text(AppLocalizations.of(formContext).tr('action.save')));
    await tester.pumpAndSettle();

    expect(api.lastCall, 'createPlantation');
    expect(api.lastPayload?['name'], 'New Field');
    expect(api.lastPayload?['todo_list'], [1]);
  });

  testWidgets('plantations screen deletes plantation', (tester) async {
    final api = FakeApiClient(
      plantations: [
        {'id': 2, 'name': 'Delete Me'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.delete')));
    await tester.pumpAndSettle();

    expect(api.lastCall, 'deletePlantation');
  });

  testWidgets('plantations screen opens detail view', (tester) async {
    final api = FakeApiClient(
      plantations: [
        {'id': 3, 'name': 'Detail Field', 'todo_list': []},
      ],
      todos: [],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Detail Field'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Detail Field'), findsWidgets);
  });

  testWidgets('plantations screen edit parses todo list', (tester) async {
    final api = FakeApiClient(
      plantations: [
        {'id': 4, 'name': 'Edit Field', 'todo_list': '[1]'},
      ],
      todos: [
        {'id': 1, 'name': 'Prune'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();

    expect(find.text('Prune'), findsOneWidget);
  });

  testWidgets('plantations screen uses image picker on mobile', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    installImagePicker(buildXFile('photo.png', Uint8List.fromList([1, 2, 3])));

    final api = FakeApiClient(
      plantations: [],
      todos: [],
    );

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_library));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    await tester.tap(find.text(AppLocalizations.of(context).tr('action.save')));
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = null;
    expect(api.lastCall, 'createPlantation');
  });

  testWidgets('plantations screen shows error on load failure', (tester) async {
    final api = FakeApiClient(throwOn: {'getPlantations'});

    await tester.pumpWidget(
      buildTestApp(
        PlantationsScreen(
          api: api,
          onLogout: () async {},
          themeController: ThemeController(),
          languageController: LanguageController(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('getPlantations failed'), findsOneWidget);
  });
}
