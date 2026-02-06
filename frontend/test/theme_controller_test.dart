import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workspace/theme/theme_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('theme controller loads stored mode', () async {
    SharedPreferences.setMockInitialValues({'takovoberry_theme_mode': 'dark'});
    final controller = ThemeController();
    await controller.load();
    expect(controller.mode, ThemeMode.dark);
  });

  test('theme controller defaults to system when missing', () async {
    final controller = ThemeController();
    await controller.load();
    expect(controller.mode, ThemeMode.system);
  });

  test('theme controller setMode persists', () async {
    final controller = ThemeController();
    await controller.setMode(ThemeMode.light);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('takovoberry_theme_mode'), 'light');
  });

  test('theme controller toggle switches modes', () async {
    final controller = ThemeController();
    await controller.setMode(ThemeMode.system);
    await controller.toggle(Brightness.dark);
    expect(controller.mode, ThemeMode.light);
    await controller.toggle(Brightness.light);
    expect(controller.mode, ThemeMode.dark);
  });
}
