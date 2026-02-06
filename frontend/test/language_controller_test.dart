import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workspace/l10n/language_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('language controller loads stored supported locale', () async {
    SharedPreferences.setMockInitialValues({'takovoberry_language_code': 'sr'});
    final controller = LanguageController();
    await controller.load();
    expect(controller.code, 'sr');
  });

  test('language controller falls back to system locale if supported', () async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.localeTestValue = const Locale('sr');
    final controller = LanguageController();
    await controller.load();
    expect(controller.code, 'sr');
    binding.platformDispatcher.clearLocaleTestValue();
  });

  test('language controller ignores unsupported locale', () async {
    final controller = LanguageController();
    await controller.setLocale(const Locale('fr'));
    expect(controller.code, 'en');
  });

  test('language controller persists supported locale', () async {
    final controller = LanguageController();
    await controller.setLocale(const Locale('sr'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('takovoberry_language_code'), 'sr');
  });
}
