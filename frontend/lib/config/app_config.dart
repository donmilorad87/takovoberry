import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String get rawBaseUrl {
    final value = dotenv.env['base_url'];
    if (value == null || value.trim().isEmpty) {
      return 'http://localhost:9080';
    }
    return value.trim();
  }

  static String get baseUrl {
    final raw = _trimTrailingSlash(rawBaseUrl);
    const suffix = '/wp-json/blueberry/v1';
    if (raw.endsWith(suffix)) {
      return raw;
    }
    return '$raw$suffix';
  }

  static bool get allowInsecureCerts {
    final value = dotenv.env['allow_insecure_certs'] ?? '';
    return value.toLowerCase() == 'true' || value == '1' || value.toLowerCase() == 'yes';
  }

  static String _trimTrailingSlash(String value) {
    var trimmed = value.trim();
    while (trimmed.endsWith('/') && trimmed.length > 1) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
