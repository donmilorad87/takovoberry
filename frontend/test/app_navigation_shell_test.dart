import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/widgets/app_navigation_shell.dart';

import 'test_app.dart';

void main() {
  testWidgets('app navigation shell renders wide layout', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1200, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;

    final destinations = [
      AppDestination(
        'One',
        Icons.looks_one,
        iconBuilder: (selected) => Icon(selected ? Icons.star : Icons.star_border),
      ),
      const AppDestination('Two', Icons.looks_two),
    ];

    await tester.pumpWidget(
      buildTestApp(
        AppNavigationShell(
          destinations: destinations,
          selectedIndex: 0,
          onSelect: (_) {},
          onLogout: () async {},
          themeMode: ThemeMode.light,
          onThemeModeChanged: (_) {},
          onToggleTheme: () {},
          languageCode: 'en',
          onLanguageChanged: (_) {},
          child: const Text('child'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('child'), findsOneWidget);

    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });
  });

  testWidgets('app navigation shell renders narrow layout with bottom bar', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(500, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;

    var loggedOut = false;
    final destinations = [
      const AppDestination('One', Icons.looks_one),
      const AppDestination('Two', Icons.looks_two),
    ];

    await tester.pumpWidget(
      buildTestApp(
        AppNavigationShell(
          destinations: destinations,
          selectedIndex: 1,
          onSelect: (_) {},
          onLogout: () async => loggedOut = true,
          themeMode: ThemeMode.dark,
          onThemeModeChanged: (_) {},
          onToggleTheme: () {},
          languageCode: 'en',
          onLanguageChanged: (_) {},
          child: const Text('child'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('child'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();
    expect(loggedOut, isTrue);

    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });
  });
}
