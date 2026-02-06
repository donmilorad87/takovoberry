import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/l10n/localization_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('localization repository loads and translates', () async {
    await LocalizationRepository.ensureLoaded();
    final en = LocalizationRepository.stringsFor('en');
    expect(en.isNotEmpty, isTrue);
    final fallback = LocalizationRepository.stringsFor('xx');
    expect(fallback.isNotEmpty, isTrue);
    final translated = LocalizationRepository.translate('en', 'login.sign_in');
    expect(translated, isNot('login.sign_in'));
    final param = LocalizationRepository.translate(
      'en',
      'email.send_count',
      params: {'count': '2'},
    );
    expect(param.contains('2'), isTrue);
  });
}
