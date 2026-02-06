import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/screens/splash_screen.dart';

import 'test_app.dart';

void main() {
  testWidgets('splash screen renders', (tester) async {
    await tester.pumpWidget(buildTestApp(const SplashScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
