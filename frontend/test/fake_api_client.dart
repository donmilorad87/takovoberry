import 'dart:typed_data';

import 'package:workspace/models/user_session.dart';
import 'package:workspace/services/api_client.dart';

class FakeApiClient extends ApiClient {
  FakeApiClient({
    this.plantations = const [],
    this.timeline = const [],
    this.visits = const [],
    this.todos = const [],
    this.analyses = const [],
    this.infrastructure = const [],
    this.transactions = const [],
    this.uploadUrl = 'https://example.com/uploaded.png',
    this.throwOn = const <String>{},
    this.loginResponse,
  }) : super(baseUrl: 'http://example.com');

  final List<Map<String, dynamic>> plantations;
  final List<Map<String, dynamic>> timeline;
  final List<Map<String, dynamic>> visits;
  final List<Map<String, dynamic>> todos;
  final List<Map<String, dynamic>> analyses;
  final List<Map<String, dynamic>> infrastructure;
  final List<Map<String, dynamic>> transactions;
  final String uploadUrl;
  final Set<String> throwOn;
  final Map<String, dynamic>? loginResponse;

  Map<String, dynamic>? lastPayload;
  String? lastCall;

  bool _shouldThrow(String key) => throwOn.contains(key);

  @override
  Future<List<dynamic>> getPlantations() async => plantations;

  @override
  Future<Map<String, dynamic>> createPlantation(Map<String, dynamic> payload) async {
    lastCall = 'createPlantation';
    lastPayload = payload;
    if (_shouldThrow('createPlantation')) throw Exception('createPlantation failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getPlantation(int id) async {
    lastCall = 'getPlantation';
    if (_shouldThrow('getPlantation')) throw Exception('getPlantation failed');
    return plantations.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updatePlantation(int id, Map<String, dynamic> payload) async {
    lastCall = 'updatePlantation';
    lastPayload = payload;
    if (_shouldThrow('updatePlantation')) throw Exception('updatePlantation failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deletePlantation(int id) async {
    lastCall = 'deletePlantation';
    if (_shouldThrow('deletePlantation')) throw Exception('deletePlantation failed');
    return {'deleted': true};
  }

  @override
  Future<List<dynamic>> getTimeline(int plantationId) async => timeline;

  @override
  Future<List<dynamic>> getVisits(int plantationId) async => visits;

  @override
  Future<Map<String, dynamic>> createVisit(int plantationId, Map<String, dynamic> payload) async {
    lastCall = 'createVisit';
    lastPayload = payload;
    if (_shouldThrow('createVisit')) throw Exception('createVisit failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getVisit(int id) async {
    lastCall = 'getVisit';
    if (_shouldThrow('getVisit')) throw Exception('getVisit failed');
    return visits.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updateVisit(int id, Map<String, dynamic> payload) async {
    lastCall = 'updateVisit';
    lastPayload = payload;
    if (_shouldThrow('updateVisit')) throw Exception('updateVisit failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deleteVisit(int id) async {
    lastCall = 'deleteVisit';
    if (_shouldThrow('deleteVisit')) throw Exception('deleteVisit failed');
    return {'deleted': true};
  }

  @override
  Future<List<dynamic>> getTodos() async => todos;

  @override
  Future<Map<String, dynamic>> createTodo(Map<String, dynamic> payload) async {
    lastCall = 'createTodo';
    lastPayload = payload;
    if (_shouldThrow('createTodo')) throw Exception('createTodo failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getTodo(int id) async {
    lastCall = 'getTodo';
    if (_shouldThrow('getTodo')) throw Exception('getTodo failed');
    return todos.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updateTodo(int id, Map<String, dynamic> payload) async {
    lastCall = 'updateTodo';
    lastPayload = payload;
    if (_shouldThrow('updateTodo')) throw Exception('updateTodo failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deleteTodo(int id) async {
    lastCall = 'deleteTodo';
    if (_shouldThrow('deleteTodo')) throw Exception('deleteTodo failed');
    return {'deleted': true};
  }

  @override
  Future<List<dynamic>> getWaterAnalyses(int plantationId) async => analyses;

  @override
  Future<List<dynamic>> getSoilAnalyses(int plantationId) async => analyses;

  @override
  Future<List<dynamic>> getSapAnalyses(int plantationId) async => analyses;

  @override
  Future<Map<String, dynamic>> createWaterAnalysis(
      int plantationId, Map<String, dynamic> payload) async {
    lastCall = 'createWaterAnalysis';
    lastPayload = payload;
    if (_shouldThrow('createWaterAnalysis')) throw Exception('createWaterAnalysis failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getWaterAnalysis(int id) async {
    lastCall = 'getWaterAnalysis';
    if (_shouldThrow('getWaterAnalysis')) throw Exception('getWaterAnalysis failed');
    return analyses.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updateWaterAnalysis(int id, Map<String, dynamic> payload) async {
    lastCall = 'updateWaterAnalysis';
    lastPayload = payload;
    if (_shouldThrow('updateWaterAnalysis')) throw Exception('updateWaterAnalysis failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deleteWaterAnalysis(int id) async {
    lastCall = 'deleteWaterAnalysis';
    if (_shouldThrow('deleteWaterAnalysis')) throw Exception('deleteWaterAnalysis failed');
    return {'deleted': true};
  }

  @override
  Future<Map<String, dynamic>> createSoilAnalysis(
      int plantationId, Map<String, dynamic> payload) async {
    lastCall = 'createSoilAnalysis';
    lastPayload = payload;
    if (_shouldThrow('createSoilAnalysis')) throw Exception('createSoilAnalysis failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getSoilAnalysis(int id) async {
    lastCall = 'getSoilAnalysis';
    if (_shouldThrow('getSoilAnalysis')) throw Exception('getSoilAnalysis failed');
    return analyses.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updateSoilAnalysis(int id, Map<String, dynamic> payload) async {
    lastCall = 'updateSoilAnalysis';
    lastPayload = payload;
    if (_shouldThrow('updateSoilAnalysis')) throw Exception('updateSoilAnalysis failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deleteSoilAnalysis(int id) async {
    lastCall = 'deleteSoilAnalysis';
    if (_shouldThrow('deleteSoilAnalysis')) throw Exception('deleteSoilAnalysis failed');
    return {'deleted': true};
  }

  @override
  Future<Map<String, dynamic>> createSapAnalysis(
      int plantationId, Map<String, dynamic> payload) async {
    lastCall = 'createSapAnalysis';
    lastPayload = payload;
    if (_shouldThrow('createSapAnalysis')) throw Exception('createSapAnalysis failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getSapAnalysis(int id) async {
    lastCall = 'getSapAnalysis';
    if (_shouldThrow('getSapAnalysis')) throw Exception('getSapAnalysis failed');
    return analyses.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updateSapAnalysis(int id, Map<String, dynamic> payload) async {
    lastCall = 'updateSapAnalysis';
    lastPayload = payload;
    if (_shouldThrow('updateSapAnalysis')) throw Exception('updateSapAnalysis failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deleteSapAnalysis(int id) async {
    lastCall = 'deleteSapAnalysis';
    if (_shouldThrow('deleteSapAnalysis')) throw Exception('deleteSapAnalysis failed');
    return {'deleted': true};
  }

  @override
  Future<List<dynamic>> getInfrastructure(int plantationId) async => infrastructure;

  @override
  Future<Map<String, dynamic>> createInfrastructure(
      int plantationId, Map<String, dynamic> payload) async {
    lastCall = 'createInfrastructure';
    lastPayload = payload;
    if (_shouldThrow('createInfrastructure')) throw Exception('createInfrastructure failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getInfrastructureItem(int id) async {
    lastCall = 'getInfrastructureItem';
    if (_shouldThrow('getInfrastructureItem')) throw Exception('getInfrastructureItem failed');
    return infrastructure.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updateInfrastructureItem(int id, Map<String, dynamic> payload) async {
    lastCall = 'updateInfrastructureItem';
    lastPayload = payload;
    if (_shouldThrow('updateInfrastructureItem')) throw Exception('updateInfrastructureItem failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deleteInfrastructureItem(int id) async {
    lastCall = 'deleteInfrastructureItem';
    if (_shouldThrow('deleteInfrastructureItem')) throw Exception('deleteInfrastructureItem failed');
    return {'deleted': true};
  }

  @override
  Future<List<dynamic>> getTransactions(int plantationId) async => transactions;

  @override
  Future<Map<String, dynamic>> createTransaction(
      int plantationId, Map<String, dynamic> payload) async {
    lastCall = 'createTransaction';
    lastPayload = payload;
    if (_shouldThrow('createTransaction')) throw Exception('createTransaction failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> getTransaction(int id) async {
    lastCall = 'getTransaction';
    if (_shouldThrow('getTransaction')) throw Exception('getTransaction failed');
    return transactions.firstWhere((item) => item['id'] == id, orElse: () => {});
  }

  @override
  Future<Map<String, dynamic>> updateTransaction(int id, Map<String, dynamic> payload) async {
    lastCall = 'updateTransaction';
    lastPayload = payload;
    if (_shouldThrow('updateTransaction')) throw Exception('updateTransaction failed');
    return payload;
  }

  @override
  Future<Map<String, dynamic>> deleteTransaction(int id) async {
    lastCall = 'deleteTransaction';
    if (_shouldThrow('deleteTransaction')) throw Exception('deleteTransaction failed');
    return {'deleted': true};
  }

  @override
  Future<Map<String, dynamic>> sendVisitsEmail(Map<String, dynamic> payload) async {
    lastCall = 'sendVisitsEmail';
    lastPayload = payload;
    if (_shouldThrow('sendVisitsEmail')) throw Exception('sendVisitsEmail failed');
    return {'sent': true};
  }

  @override
  Future<Map<String, dynamic>> sendAnalysesEmail(Map<String, dynamic> payload) async {
    lastCall = 'sendAnalysesEmail';
    lastPayload = payload;
    if (_shouldThrow('sendAnalysesEmail')) throw Exception('sendAnalysesEmail failed');
    return {'sent': true};
  }

  @override
  Future<Map<String, dynamic>> sendTimelineEmail(Map<String, dynamic> payload) async {
    lastCall = 'sendTimelineEmail';
    lastPayload = payload;
    if (_shouldThrow('sendTimelineEmail')) throw Exception('sendTimelineEmail failed');
    return {'sent': true};
  }

  @override
  Future<Map<String, dynamic>> sendInfrastructureEmail(Map<String, dynamic> payload) async {
    lastCall = 'sendInfrastructureEmail';
    lastPayload = payload;
    if (_shouldThrow('sendInfrastructureEmail')) throw Exception('sendInfrastructureEmail failed');
    return {'sent': true};
  }

  @override
  Future<Map<String, dynamic>> uploadMediaBytes({
    required Uint8List bytes,
    required String filename,
    String fieldName = 'file',
  }) async {
    lastCall = 'uploadMediaBytes';
    if (_shouldThrow('uploadMediaBytes')) throw Exception('uploadMediaBytes failed');
    return {'url': uploadUrl};
  }

  @override
  Future<UserSession> login({required String username, required String password}) async {
    lastCall = 'login';
    if (_shouldThrow('login')) throw Exception('login failed');
    final data = loginResponse ?? {
      'token': 'token',
      'user_id': 1,
      'username': username,
      'display_name': 'Test',
      'expires_in': 3600,
    };
    return UserSession.fromLoginResponse(data, baseUrl: baseUrl);
  }
}
