import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workspace/config/app_config.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppConfig.loadServerUrl();
  });

  test('app config trims base url and appends api suffix', () {
    dotenv.loadFromString(envString: 'base_url=https://example.com/');
    expect(AppConfig.rawBaseUrl, 'https://example.com/');
    expect(AppConfig.baseUrl, 'https://example.com/wp-json/blueberry/v1');
  });

  test('app config uses default base url when missing', () {
    dotenv.loadFromString(envString: 'allow_insecure_certs=false');
    expect(AppConfig.rawBaseUrl, 'http://localhost:9080');
  });

  test('app config trims multiple trailing slashes', () {
    dotenv.loadFromString(envString: 'base_url=https://example.com///');
    expect(AppConfig.baseUrl, 'https://example.com/wp-json/blueberry/v1');
  });

  test('app config preserves base url when already contains suffix', () {
    dotenv.loadFromString(envString: 'base_url=https://example.com/wp-json/blueberry/v1');
    expect(AppConfig.baseUrl, 'https://example.com/wp-json/blueberry/v1');
  });

  test('app config parses allow insecure certs', () {
    dotenv.loadFromString(envString: 'allow_insecure_certs=true');
    expect(AppConfig.allowInsecureCerts, isTrue);
    dotenv.loadFromString(envString: 'allow_insecure_certs=1');
    expect(AppConfig.allowInsecureCerts, isTrue);
    dotenv.loadFromString(envString: 'allow_insecure_certs=no');
    expect(AppConfig.allowInsecureCerts, isFalse);
  });

  group('server url', () {
    test('normalizes valid input', () {
      expect(AppConfig.normalizeServerUrl(' https://example.com/ '), 'https://example.com');
      expect(AppConfig.normalizeServerUrl('http://10.0.2.2:9443'), 'http://10.0.2.2:9443');
      expect(AppConfig.normalizeServerUrl('example.com'), 'https://example.com');
    });

    test('rejects invalid input', () {
      expect(AppConfig.normalizeServerUrl(''), isNull);
      expect(AppConfig.normalizeServerUrl('   '), isNull);
      expect(AppConfig.normalizeServerUrl('ftp://example.com'), isNull);
      expect(AppConfig.normalizeServerUrl('https://'), isNull);
      expect(AppConfig.normalizeServerUrl('not a url'), isNull);
    });

    test('is null until saved', () {
      expect(AppConfig.serverUrl, isNull);
    });

    test('saved server overrides .env and survives reload', () async {
      dotenv.loadFromString(envString: 'base_url=https://env.example.com');
      await AppConfig.saveServerUrl('https://saved.example.com');
      expect(AppConfig.baseUrl, 'https://saved.example.com/wp-json/blueberry/v1');

      await AppConfig.loadServerUrl();
      expect(AppConfig.serverUrl, 'https://saved.example.com');
    });
  });
}
