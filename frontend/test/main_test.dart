import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workspace/main.dart' as app;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('main initializes and sets http overrides when enabled', (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() {
      HttpOverrides.global = null;
    });
    await app.main();
    await tester.pumpAndSettle();
    expect(HttpOverrides.current, isNotNull);
    HttpOverrides.current!.createHttpClient(null);
  });
}
