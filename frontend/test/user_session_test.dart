import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/models/user_session.dart';

void main() {
  test('user session serializes and deserializes', () {
    final session = UserSession(
      token: 'token',
      userId: 5,
      username: 'user',
      displayName: 'User',
      baseUrl: 'http://example.com',
      expiresIn: 3600,
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final json = session.toJson();
    final restored = UserSession.fromJson(json);
    expect(restored.token, 'token');
    expect(restored.userId, 5);
    expect(restored.username, 'user');
    expect(restored.displayName, 'User');
    expect(restored.baseUrl, 'http://example.com');
    expect(restored.expiresIn, 3600);
  });

  test('user session from login response', () {
    final session = UserSession.fromLoginResponse(
      {
        'token': 'jwt',
        'user_id': 9,
        'username': 'alice',
        'display_name': 'Alice',
        'expires_in': 1800,
      },
      baseUrl: 'http://base',
    );
    expect(session.token, 'jwt');
    expect(session.userId, 9);
    expect(session.baseUrl, 'http://base');
    expect(session.expiresIn, 1800);
  });
}
