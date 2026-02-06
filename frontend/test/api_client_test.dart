import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:workspace/services/api_client.dart';

void main() {
  test('api client normalizes base url', () {
    final api = ApiClient(baseUrl: 'http://example.com/');
    expect(api.baseUrl, 'http://example.com');
  });

  test('api client can allow insecure certs in dev', () {
    final api = ApiClient(baseUrl: 'http://example.com', allowInsecureCerts: true);
    expect(api.baseUrl, 'http://example.com');
  });

  test('api client adds auth and language headers', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request as http.Request;
      return http.Response(jsonEncode({'ok': true}), 200, headers: {'content-type': 'application/json'});
    });

    final api = ApiClient(
      baseUrl: 'http://example.com',
      token: 'jwt',
      languageCodeProvider: () => 'sr',
      client: client,
    );

    await api.testRequest('GET', '/test');
    expect(captured.headers['Authorization'], 'Bearer jwt');
    expect(captured.headers['Accept-Language'], 'sr');
    expect(captured.headers['Language'], 'sr');
    expect(captured.headers['Content-Type'], 'application/json');
  });

  test('api client handles json body for post/put/delete', () async {
    final calls = <String, String>{};
    final client = MockClient((request) async {
      calls[request.method] = request.body;
      return http.Response(jsonEncode({'ok': true}), 200, headers: {'content-type': 'application/json'});
    });

    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    await api.testRequest('POST', '/test', body: {'a': 1});
    await api.testRequest('PUT', '/test', body: {'b': 2});
    await api.testRequest('DELETE', '/test', body: {'c': 3});

    expect(calls['POST'], jsonEncode({'a': 1}));
    expect(calls['PUT'], jsonEncode({'b': 2}));
    expect(calls['DELETE'], jsonEncode({'c': 3}));
  });

  test('api client returns empty map on empty body', () async {
    final client = MockClient((request) async {
      return http.Response('', 200, headers: {'content-type': 'application/json'});
    });

    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    final result = await api.testRequest('GET', '/empty');
    expect(result, {});
  });

  test('api client throws on non-2xx response', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'message': 'Bad request'}), 400,
          headers: {'content-type': 'application/json'});
    });
    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    expect(
      () => api.testRequest('GET', '/bad'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Bad request')),
    );
  });

  test('api client uses error field when present', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({'error': 'Oops'}),
        400,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    expect(
      () => api.testRequest('GET', '/bad'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Oops')),
    );
  });

  test('api client falls back when error payload missing', () async {
    final client = MockClient((request) async {
      return http.Response('oops', 500, headers: {'content-type': 'text/plain'});
    });
    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    expect(
      () => api.testRequest('GET', '/bad'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('500'))),
    );
  });

  test('api client detects html response', () async {
    final client = MockClient((request) async {
      return http.Response('<!DOCTYPE html><html></html>', 200, headers: {'content-type': 'text/html'});
    });
    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    expect(() => api.testRequest('GET', '/html'), throwsA(isA<ApiException>()));
  });

  test('api client throws on invalid json response', () async {
    final client = MockClient((request) async {
      return http.Response('not-json', 200, headers: {'content-type': 'application/json'});
    });
    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    expect(() => api.testRequest('GET', '/badjson'), throwsA(isA<Object>()));
  });

  test('api client throws on unsupported method', () async {
    final api = ApiClient(baseUrl: 'http://example.com');
    expect(() => api.testRequest('PATCH', '/bad'), throwsA(isA<ApiException>()));
  });

  test('api client throws when body cannot be encoded', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({'ok': true}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    expect(
      () => api.testRequest('POST', '/bad', body: {'bad': Object()}),
      throwsA(isA<Object>()),
    );
  });

  test('api client uploadMediaBytes uses multipart and returns json', () async {
    final client = _MultipartClient((request) async {
      final body = await request.finalize().toBytes();
      expect(body.isNotEmpty, isTrue);
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({'url': 'https://example.com/file.png'}))),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    final result = await api.uploadMediaBytes(
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'file.png',
    );
    expect(result['url'], 'https://example.com/file.png');
  });

  test('api client uploadMediaBytes throws on failure', () async {
    final client = _MultipartClient((request) async {
      return http.StreamedResponse(Stream.value(utf8.encode('bad')), 400, headers: {
        'content-type': 'text/plain',
      });
    });

    final api = ApiClient(baseUrl: 'http://example.com', client: client);
    expect(
      () => api.uploadMediaBytes(bytes: Uint8List(1), filename: 'file.pdf'),
      throwsA(isA<ApiException>()),
    );
  });
}

typedef StreamedHandler = Future<http.StreamedResponse> Function(http.BaseRequest request);

class _MultipartClient extends http.BaseClient {
  _MultipartClient(this.handler);

  final StreamedHandler handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return handler(request);
  }
}
