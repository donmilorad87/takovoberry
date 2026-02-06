import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:workspace/config/app_config.dart';

void main() {
  test('app config trims base url and appends api suffix', () {
    dotenv.testLoad(fileInput: 'base_url=https://example.com/');
    expect(AppConfig.rawBaseUrl, 'https://example.com/');
    expect(AppConfig.baseUrl, 'https://example.com/wp-json/blueberry/v1');
  });

  test('app config uses default base url when missing', () {
    dotenv.testLoad(fileInput: '');
    expect(AppConfig.rawBaseUrl, 'http://localhost:8080');
  });

  test('app config trims multiple trailing slashes', () {
    dotenv.testLoad(fileInput: 'base_url=https://example.com///');
    expect(AppConfig.baseUrl, 'https://example.com/wp-json/blueberry/v1');
  });

  test('app config preserves base url when already contains suffix', () {
    dotenv.testLoad(fileInput: 'base_url=https://example.com/wp-json/blueberry/v1');
    expect(AppConfig.baseUrl, 'https://example.com/wp-json/blueberry/v1');
  });

  test('app config parses allow insecure certs', () {
    dotenv.testLoad(fileInput: 'allow_insecure_certs=true');
    expect(AppConfig.allowInsecureCerts, isTrue);
    dotenv.testLoad(fileInput: 'allow_insecure_certs=1');
    expect(AppConfig.allowInsecureCerts, isTrue);
    dotenv.testLoad(fileInput: 'allow_insecure_certs=no');
    expect(AppConfig.allowInsecureCerts, isFalse);
  });
}
