import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:flutter/foundation.dart';

import '../l10n/localization_repository.dart';
import '../models/user_session.dart';

class ApiClient {
  /// Base REST client for the WordPress Blueberry API.
  ApiClient({
    required String baseUrl,
    this.token,
    bool allowInsecureCerts = false,
    this.languageCodeProvider,
    http.Client? client,
  })  : _baseUrl = _normalize(baseUrl),
        _client = client ?? _createClient(allowInsecureCerts);

  final String _baseUrl;
  final String? token;
  final http.Client _client;
  final String Function()? languageCodeProvider;

  String get baseUrl => _baseUrl;

  /// Authenticate with WordPress and return a session containing JWT.
  Future<UserSession> login({
    required String username,
    required String password,
  }) async {
    final data = await _requestJson('POST', '/login', body: {
      'username': username,
      'password': password,
    });
    return UserSession.fromLoginResponse(data, baseUrl: _baseUrl);
  }

  Future<List<dynamic>> getPlantations() async {
    final data = await _requestJson('GET', '/plantations');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createPlantation(Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/plantations', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getPlantation(int id) async {
    final data = await _requestJson('GET', '/plantations/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updatePlantation(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/plantations/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deletePlantation(int id) async {
    final data = await _requestJson('DELETE', '/plantations/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getTodos() async {
    final data = await _requestJson('GET', '/todos');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createTodo(Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/todos', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getTodo(int id) async {
    final data = await _requestJson('GET', '/todos/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTodo(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/todos/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteTodo(int id) async {
    final data = await _requestJson('DELETE', '/todos/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getVisits(int plantationId) async {
    final data = await _requestJson('GET', '/plantations/$plantationId/visits');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createVisit(int plantationId, Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/plantations/$plantationId/visits', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getVisit(int id) async {
    final data = await _requestJson('GET', '/visits/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateVisit(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/visits/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteVisit(int id) async {
    final data = await _requestJson('DELETE', '/visits/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getInfrastructure(int plantationId) async {
    final data = await _requestJson('GET', '/plantations/$plantationId/infrastructure');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createInfrastructure(int plantationId, Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/plantations/$plantationId/infrastructure', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getInfrastructureItem(int id) async {
    final data = await _requestJson('GET', '/infrastructure/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateInfrastructureItem(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/infrastructure/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteInfrastructureItem(int id) async {
    final data = await _requestJson('DELETE', '/infrastructure/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getTransactions(int plantationId) async {
    final data = await _requestJson('GET', '/plantations/$plantationId/transactions');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createTransaction(int plantationId, Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/plantations/$plantationId/transactions', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getTransaction(int id) async {
    final data = await _requestJson('GET', '/transactions/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTransaction(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/transactions/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteTransaction(int id) async {
    final data = await _requestJson('DELETE', '/transactions/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getWaterAnalyses(int plantationId) async {
    final data = await _requestJson('GET', '/plantations/$plantationId/water-analyses');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createWaterAnalysis(int plantationId, Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/plantations/$plantationId/water-analyses', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getWaterAnalysis(int id) async {
    final data = await _requestJson('GET', '/water-analyses/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateWaterAnalysis(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/water-analyses/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteWaterAnalysis(int id) async {
    final data = await _requestJson('DELETE', '/water-analyses/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getSoilAnalyses(int plantationId) async {
    final data = await _requestJson('GET', '/plantations/$plantationId/soil-analyses');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createSoilAnalysis(int plantationId, Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/plantations/$plantationId/soil-analyses', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getSoilAnalysis(int id) async {
    final data = await _requestJson('GET', '/soil-analyses/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateSoilAnalysis(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/soil-analyses/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteSoilAnalysis(int id) async {
    final data = await _requestJson('DELETE', '/soil-analyses/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getSapAnalyses(int plantationId) async {
    final data = await _requestJson('GET', '/plantations/$plantationId/sap-analyses');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createSapAnalysis(int plantationId, Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/plantations/$plantationId/sap-analyses', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getSapAnalysis(int id) async {
    final data = await _requestJson('GET', '/sap-analyses/$id');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateSapAnalysis(int id, Map<String, dynamic> payload) async {
    final data = await _requestJson('PUT', '/sap-analyses/$id', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteSapAnalysis(int id) async {
    final data = await _requestJson('DELETE', '/sap-analyses/$id');
    return data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getTimeline(int plantationId) async {
    final data = await _requestJson('GET', '/plantations/$plantationId/timeline');
    return data as List<dynamic>;
  }

  Future<Map<String, dynamic>> sendVisitsEmail(Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/emails/visits', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendInfrastructureEmail(Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/emails/infrastructure', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendAnalysesEmail(Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/emails/analyses', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendTimelineEmail(Map<String, dynamic> payload) async {
    final data = await _requestJson('POST', '/emails/timeline', body: payload);
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> uploadMediaBytes({
    required Uint8List bytes,
    required String filename,
    String fieldName = 'file',
  }) async {
    final request = http.MultipartRequest('POST', _resolve('/media'));
    request.headers.addAll(_headers(json: false));
    request.files.add(http.MultipartFile.fromBytes(fieldName, bytes, filename: filename));
    _logRequest('POST', request.url, body: {
      'multipart': true,
      'field': fieldName,
      'filename': filename,
      'bytes': bytes.length,
    });

    http.Response response;
    try {
      final streamed = await _client.send(request);
      response = await http.Response.fromStream(streamed);
    } catch (error, stack) {
      _logError('POST', request.url, error, stack);
      rethrow;
    }

    _logResponse('POST', request.url, response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(_errorMessage(response));
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  @visibleForTesting
  Future<dynamic> testRequest(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _requestJson(method, path, body: body);
  }

  /// Generic JSON request handler used by all CRUD methods.
  Future<dynamic> _requestJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = _resolve(path);
    http.Response response;

    _logRequest(method, uri, body: body);
    switch (method) {
      case 'GET':
        try {
          response = await _client.get(uri, headers: _headers());
        } catch (error, stack) {
          _logError(method, uri, error, stack);
          rethrow;
        }
        break;
      case 'POST':
        try {
          response = await _client.post(
            uri,
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          );
        } catch (error, stack) {
          _logError(method, uri, error, stack);
          rethrow;
        }
        break;
      case 'PUT':
        try {
          response = await _client.put(
            uri,
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          );
        } catch (error, stack) {
          _logError(method, uri, error, stack);
          rethrow;
        }
        break;
      case 'DELETE':
        try {
          response = await _client.delete(
            uri,
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          );
        } catch (error, stack) {
          _logError(method, uri, error, stack);
          rethrow;
        }
        break;
      default:
        throw ApiException(_errorUnsupportedMethod(method));
    }

    _logResponse(method, uri, response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(_errorMessage(response));
    }

    if (response.body.isEmpty) {
      return {};
    }

    try {
      _ensureJsonResponse(response);
      return jsonDecode(response.body);
    } catch (error, stack) {
      _logError(method, uri, error, stack);
      rethrow;
    }
  }

  /// Build headers with optional JSON content-type and bearer token.
  Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    final language = languageCodeProvider?.call();
    if (language != null && language.isNotEmpty) {
      headers['Accept-Language'] = language;
      headers['Language'] = language;
    }
    if (json) {
      headers['Content-Type'] = 'application/json';
    }
    if (token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _resolve(String path) {
    return Uri.parse('$_baseUrl$path');
  }

  String _errorMessage(http.Response response) {
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data.containsKey('message')) {
        return data['message'] as String;
      }
      if (data.containsKey('error')) {
        return data['error'] as String;
      }
    } catch (_) {
      // ignore
    }
    return _errorRequestFailed(response.statusCode);
  }

  /// Detect cases where WordPress returns HTML (e.g., setup screen) instead of JSON.
  void _ensureJsonResponse(http.Response response) {
    final contentType = response.headers['content-type'] ?? '';
    if (contentType.toLowerCase().contains('json')) {
      return;
    }
    final snippet = response.body.trimLeft();
    if (snippet.startsWith('<!DOCTYPE html') || snippet.startsWith('<html')) {
      throw ApiException(_errorHtmlResponse());
    }
  }

  String _errorUnsupportedMethod(String method) {
    final language = languageCodeProvider?.call() ?? 'en';
    return LocalizationRepository.translate(
      language,
      'error.unsupported_method',
      params: {'method': method},
    );
  }

  String _errorRequestFailed(int statusCode) {
    final language = languageCodeProvider?.call() ?? 'en';
    return LocalizationRepository.translate(
      language,
      'error.request_failed',
      params: {'status': statusCode.toString()},
    );
  }

  String _errorHtmlResponse() {
    final language = languageCodeProvider?.call() ?? 'en';
    return LocalizationRepository.translate(language, 'error.html_response');
  }

  static String _normalize(String baseUrl) {
    final trimmed = baseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Allow self-signed certs in local dev when explicitly enabled.
  static http.Client _createClient(bool allowInsecureCerts) {
    if (kIsWeb || !allowInsecureCerts) {
      return http.Client();
    }
    final io = HttpClient();
    io.badCertificateCallback = (cert, host, port) => true;
    return IOClient(io);
  }

  void _logRequest(String method, Uri uri, {Map<String, dynamic>? body}) {
    if (!kDebugMode) {
      return;
    }
    final summary = _summarizeBody(body);
    debugPrint('[ApiClient] $method $uri ${summary.isEmpty ? '' : summary}');
  }

  void _logResponse(String method, Uri uri, http.Response response) {
    if (!kDebugMode) {
      return;
    }
    final contentType = response.headers['content-type'] ?? '';
    final length = response.bodyBytes.length;
    debugPrint('[ApiClient] $method $uri -> ${response.statusCode} '
        '(${length} bytes, $contentType)');
    if (response.statusCode >= 400) {
      final snippet = response.body.trim();
      final clipped = snippet.length > 400 ? '${snippet.substring(0, 400)}…' : snippet;
      if (clipped.isNotEmpty) {
        debugPrint('[ApiClient] error body: $clipped');
      }
    }
  }

  void _logError(String method, Uri uri, Object error, StackTrace stack) {
    if (!kDebugMode) {
      return;
    }
    debugPrint('[ApiClient] $method $uri exception: $error');
    debugPrint(stack.toString());
  }

  String _summarizeBody(Map<String, dynamic>? body) {
    if (body == null || body.isEmpty) {
      return '';
    }
    try {
      final encoded = jsonEncode(body);
      final keys = body.keys.join(',');
      return '(keys: [$keys], bytes: ${encoded.length})';
    } catch (_) {
      return '(body: [unserializable])';
    }
  }
}

class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
