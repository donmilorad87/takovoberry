import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';

class LanguageController extends ChangeNotifier {
  LanguageController();

  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  String get code => _locale.languageCode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_storageKey);
    if (stored != null && _isSupported(stored)) {
      _locale = Locale(stored);
      return;
    }
    final systemCode = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    _locale = _isSupported(systemCode) ? Locale(systemCode) : const Locale('en');
  }

  Future<void> setLocale(Locale locale) async {
    if (!_isSupported(locale.languageCode)) {
      return;
    }
    _locale = Locale(locale.languageCode);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, _locale.languageCode);
  }

  static const String _storageKey = 'takovoberry_language_code';

  bool _isSupported(String languageCode) {
    return AppLocalizations.supportedLocales
        .any((locale) => locale.languageCode == languageCode);
  }
}
