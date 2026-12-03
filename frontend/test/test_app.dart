import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/l10n/app_localizations.dart';
import 'test_helpers.dart';

Widget buildTestApp(Widget child) {
  // Serve a tiny image for every network request so Image.network works offline.
  HttpOverrides.global = TestHttpOverrides(responseBytes: transparentImageBytes());
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  );
}
