import 'dart:convert';

import 'package:flutter/services.dart';

class LocalizationRepository {
  static Map<String, Map<String, String>>? _translations;

  static Future<void> ensureLoaded() async {
    if (_translations != null) {
      return;
    }
    final raw = await rootBundle.loadString('assets/i18n.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _translations = decoded.map((language, values) {
      final map = (values as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, value.toString()),
      );
      return MapEntry(language, map);
    });
  }

  static Map<String, String> stringsFor(String languageCode) {
    final data = _translations ?? {};
    if (data.containsKey(languageCode)) {
      return data[languageCode]!;
    }
    return data['en'] ?? const {};
  }

  static String translate(
    String languageCode,
    String key, {
    Map<String, String> params = const {},
  }) {
    final strings = stringsFor(languageCode);
    var value = strings[key] ?? key;
    params.forEach((paramKey, paramValue) {
      value = value.replaceAll('{$paramKey}', paramValue);
    });
    return value;
  }
}
