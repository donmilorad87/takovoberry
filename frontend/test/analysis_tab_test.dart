import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/analysis_tab.dart';
import 'package:workspace/l10n/app_localizations.dart';
import 'package:workspace/widgets/media_preview.dart';

import 'fake_api_client.dart';
import 'test_app.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('analysis tab shows email button after selection', (WidgetTester tester) async {
    final api = FakeApiClient(
      analyses: [
        {
          'id': 1,
          'date': '2026-01-05',
          'url': 'https://example.com/water.pdf',
        },
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        AnalysisTab(
          title: 'Water analysis',
          titleKey: 'date',
          analysisType: 'water',
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          loadItems: () async => api.analyses,
          createItem: (payload) async => payload,
          getItem: (id) async => api.analyses.first,
          updateItem: (id, payload) async => payload,
          deleteItem: (id) async => {'deleted': true},
        ),
      ),
    );

    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AnalysisTab));
    final sendLabel = AppLocalizations.of(context).tr('email.send');
    expect(find.textContaining(sendLabel), findsNothing);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();

    expect(find.textContaining(sendLabel), findsOneWidget);

    await tester.tap(find.textContaining(sendLabel));
    await tester.pumpAndSettle();

    final dialogTitle = AppLocalizations.of(context).tr(
      'email.send_title',
      params: {'title': 'Water analysis'},
    );
    expect(find.text(dialogTitle), findsOneWidget);
    await tester.tap(find.text(AppLocalizations.of(context).tr('action.cancel')));
    await tester.pumpAndSettle();
  });

  testWidgets('analysis tab opens pdf preview on tap', (WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(600, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    pdfViewerBuilderOverride = (url, controller) => const Text('PDF preview');
    final api = FakeApiClient(
      analyses: [
        {'id': 1, 'date': '2026-01-05', 'url': 'https://example.com/water.pdf'},
      ],
    );

    await tester.pumpWidget(
      buildTestApp(
        AnalysisTab(
          title: 'Water analysis',
          titleKey: 'date',
          analysisType: 'water',
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          loadItems: () async => api.analyses,
          createItem: (payload) async => payload,
          getItem: (id) async => api.analyses.first,
          updateItem: (id, payload) async => payload,
          deleteItem: (id) async => {'deleted': true},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(find.text('PDF preview'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    pdfViewerBuilderOverride = null;
    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });
  });

  testWidgets('analysis tab uploads pdf and creates item', (WidgetTester tester) async {
    final api = FakeApiClient(uploadUrl: 'https://example.com/upload.pdf');
    final created = <Map<String, dynamic>>[];
    installFilePicker(
      buildFilePickerResult('report.pdf', Uint8List.fromList([1, 2, 3])),
    );

    await tester.pumpWidget(
      buildTestApp(
        AnalysisTab(
          title: 'Water analysis',
          titleKey: 'date',
          analysisType: 'water',
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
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

    await tester.tap(find.byIcon(Icons.upload_file));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AlertDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('action.save')));
    await tester.pumpAndSettle();

    expect(created.isNotEmpty, isTrue);
    expect(created.first['url'], 'https://example.com/upload.pdf');
  });

  testWidgets('analysis tab shows error on load failure', (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        AnalysisTab(
          title: 'Water analysis',
          titleKey: 'date',
          analysisType: 'water',
          api: FakeApiClient(),
          plantationId: 1,
          plantationName: 'North Field',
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

  testWidgets('analysis tab edit and delete flows', (WidgetTester tester) async {
    final api = FakeApiClient(
      analyses: [
        {'id': 1, 'date': '2026-01-05', 'url': 'https://example.com/a.pdf'},
      ],
    );
    var updated = false;
    var deleted = false;

    await tester.pumpWidget(
      buildTestApp(
        AnalysisTab(
          title: 'Water analysis',
          titleKey: 'date',
          analysisType: 'water',
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          loadItems: () async => api.analyses,
          createItem: (payload) async => payload,
          getItem: (id) async => api.analyses.first,
          updateItem: (id, payload) async {
            updated = true;
            return payload;
          },
          deleteItem: (id) async {
            deleted = true;
            return {'deleted': true};
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(updated, isTrue);

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });

  testWidgets('analysis tab shows error when email send fails', (WidgetTester tester) async {
    final api = FakeApiClient(
      analyses: [
        {'id': 1, 'date': '2026-01-05', 'url': 'https://example.com/a.pdf'},
      ],
      throwOn: {'sendAnalysesEmail'},
    );

    await tester.pumpWidget(
      buildTestApp(
        AnalysisTab(
          title: 'Water analysis',
          titleKey: 'date',
          analysisType: 'water',
          api: api,
          plantationId: 1,
          plantationName: 'North Field',
          loadItems: () async => api.analyses,
          createItem: (payload) async => payload,
          getItem: (id) async => api.analyses.first,
          updateItem: (id, payload) async => payload,
          deleteItem: (id) async => {'deleted': true},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();

    final context = tester.element(find.byType(AnalysisTab));
    await tester.tap(find.textContaining(AppLocalizations.of(context).tr('email.send')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.tap(find.text(AppLocalizations.of(context).tr('action.send')));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsWidgets);
  });
}
