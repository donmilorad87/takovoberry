import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/l10n/app_localizations.dart';
import 'package:workspace/l10n/localization_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('app localizations delegate loads supported locale', () async {
    await LocalizationRepository.ensureLoaded();
    const delegate = AppLocalizations.delegate;
    expect(delegate.isSupported(const Locale('en')), isTrue);
    expect(delegate.isSupported(const Locale('sr')), isTrue);
    expect(delegate.isSupported(const Locale('fr')), isFalse);
    final en = await delegate.load(const Locale('en'));
    expect(en.tr('login.sign_in'), isNot('login.sign_in'));
  });

  testWidgets('app localizations throws when missing in context', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Placeholder()));
    expect(() => AppLocalizations.of(tester.element(find.byType(Placeholder))),
        throwsStateError);
  });
}
