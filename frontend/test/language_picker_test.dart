import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/language_picker.dart';
import 'package:workspace/l10n/app_localizations.dart';

import 'test_app.dart';

void main() {
  testWidgets('language picker opens dialog and selects language', (tester) async {
    Locale? selected;

    await tester.pumpWidget(
      buildTestApp(
        Center(
          child: LanguagePicker(
            languageCode: 'en',
            onLanguageChanged: (locale) => selected = locale,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(LanguagePicker));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(SimpleDialog));
    final t = AppLocalizations.of(context);
    await tester.tap(find.text(t.tr('language.sr')));
    await tester.pumpAndSettle();

    expect(selected?.languageCode, 'sr');
  });
}
