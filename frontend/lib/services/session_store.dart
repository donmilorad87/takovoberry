import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_session.dart';

class SessionStore {
  static const String _sessionKey = 'takovoberry_session';
  static final FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  Future<UserSession?> load() async {
    // Prefer secure storage; fallback to SharedPreferences for web/unsupported.
    final raw = await _readSecure(_sessionKey) ?? await _readPrefs(_sessionKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      return UserSession.fromJson(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(UserSession session) async {
    final payload = session.toJson();
    // Write to secure storage first; if that fails, use SharedPreferences.
    final wroteSecure = await _writeSecure(_sessionKey, payload);
    if (!wroteSecure) {
      await _writePrefs(_sessionKey, payload);
    } else {
      await _deletePrefs(_sessionKey);
    }
  }

  Future<void> clear() async {
    await _deleteSecure(_sessionKey);
    await _deletePrefs(_sessionKey);
  }

  Future<String?> _readSecure(String key) async {
    try {
      return await _secureStorage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<bool> _writeSecure(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _deleteSecure(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {
      // ignore
    }
  }

  Future<String?> _readPrefs(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writePrefs(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  Future<void> _deletePrefs(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
