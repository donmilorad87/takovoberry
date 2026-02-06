import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:workspace/models/user_session.dart';
import 'package:workspace/services/session_store.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('session store loads from secure storage first', () async {
    final secure = SecureStorageMock();
    secure.install();
    final session = UserSession(
      token: 'token',
      userId: 1,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com',
    );
    secure.setValue('takovoberry_session', session.toJson());

    final store = SessionStore();
    final loaded = await store.load();
    expect(loaded?.token, 'token');
    secure.dispose();
  });

  test('session store loads from prefs when secure storage empty', () async {
    final secure = SecureStorageMock();
    secure.install();
    final session = UserSession(
      token: 'token',
      userId: 2,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com',
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('takovoberry_session', session.toJson());

    final store = SessionStore();
    final loaded = await store.load();
    expect(loaded?.userId, 2);
    secure.dispose();
  });

  test('session store falls back when secure storage read fails', () async {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read') {
        throw PlatformException(code: 'fail');
      }
      return null;
    });

    final session = UserSession(
      token: 'token',
      userId: 10,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com',
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('takovoberry_session', session.toJson());

    final store = SessionStore();
    final loaded = await store.load();
    expect(loaded?.userId, 10);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('session store saves to secure storage and clears prefs', () async {
    final secure = SecureStorageMock();
    secure.install();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('takovoberry_session', 'legacy');

    final store = SessionStore();
    final session = UserSession(
      token: 'token',
      userId: 3,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com',
    );
    await store.save(session);

    expect(prefs.getString('takovoberry_session'), isNull);
    secure.dispose();
  });

  test('session store falls back to prefs when secure storage write fails', () async {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'write') {
        throw PlatformException(code: 'fail');
      }
      return null;
    });

    final store = SessionStore();
    final session = UserSession(
      token: 'token',
      userId: 4,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com',
    );
    await store.save(session);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('takovoberry_session'), isNotNull);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('session store clears both stores', () async {
    final secure = SecureStorageMock();
    secure.install();
    secure.setValue('takovoberry_session', 'value');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('takovoberry_session', 'value');

    final store = SessionStore();
    await store.clear();

    expect(prefs.getString('takovoberry_session'), isNull);
    secure.dispose();
  });
}
