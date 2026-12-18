import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'l10n/language_controller.dart';
import 'l10n/localization_repository.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load local runtime configuration (base_url, allow_insecure_certs, etc).
  await dotenv.load(fileName: '.env');
  await LocalizationRepository.ensureLoaded();
  final themeController = ThemeController();
  await themeController.load();
  final languageController = LanguageController();
  await languageController.load();
  // Allow self-signed TLS during local development when explicitly enabled; never in a release build,
  // because .env is bundled as an asset and a dev .env would turn certificate checks off for every host.
  if (AppConfig.allowInsecureCerts && !kReleaseMode) {
    HttpOverrides.global = _InsecureHttpOverrides();
  }
  runApp(
    TakovoBerryApp(
      themeController: themeController,
      languageController: languageController,
    ),
  );
}

class _InsecureHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    // Only used in local dev; never enable this in production.
    final client = super.createHttpClient(context);
    client.badCertificateCallback = (_, __, ___) => true;
    return client;
  }
}
