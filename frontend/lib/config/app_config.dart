import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const String _serverUrlKey = 'takovoberry_server_url';
  static String? _serverUrl;

  /// Server root chosen in the app, or null until the user picks one.
  static String? get serverUrl => _serverUrl;

  static Future<void> loadServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = prefs.getString(_serverUrlKey);
  }

  static Future<void> saveServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverUrlKey, url);
    _serverUrl = url;
  }

  /// Returns [input] as an http(s) server root without a trailing slash
  /// (https:// is assumed when no scheme is given), or null if it is not a valid URL.
  static String? normalizeServerUrl(String input) {
    var value = input.trim();
    if (value.isEmpty || value.contains(' ')) {
      return null;
    }
    if (!value.contains('://')) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
      return null;
    }
    return _trimTrailingSlash(value);
  }

  static String get rawBaseUrl {
    final saved = _serverUrl;
    if (saved != null && saved.isNotEmpty) {
      return saved;
    }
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
