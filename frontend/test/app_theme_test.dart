import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/theme/app_theme.dart';

void main() {
  test('app theme builds light and dark themes', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.primary, isNotNull);
    expect(dark.colorScheme.primary, isNotNull);
  });
}
