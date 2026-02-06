import 'dart:convert';

class UserSession {
  UserSession({
    required this.token,
    required this.userId,
    required this.username,
    required this.displayName,
    required this.baseUrl,
    this.expiresIn,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String token;
  final int userId;
  final String username;
  final String displayName;
  final String baseUrl;
  final int? expiresIn;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'token': token,
      'user_id': userId,
      'username': username,
      'display_name': displayName,
      'base_url': baseUrl,
      'expires_in': expiresIn,
      'created_at': createdAt.toIso8601String(),
    };
  }

  String toJson() => jsonEncode(toMap());

  factory UserSession.fromMap(Map<String, dynamic> map) {
    return UserSession(
      token: map['token'] as String,
      userId: (map['user_id'] as num).toInt(),
      username: map['username'] as String? ?? '',
      displayName: map['display_name'] as String? ?? '',
      baseUrl: map['base_url'] as String? ?? '',
      expiresIn: map['expires_in'] is num ? (map['expires_in'] as num).toInt() : null,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  factory UserSession.fromJson(String json) {
    return UserSession.fromMap(jsonDecode(json) as Map<String, dynamic>);
  }

  factory UserSession.fromLoginResponse(
    Map<String, dynamic> data, {
    required String baseUrl,
  }) {
    return UserSession(
      token: data['token'] as String,
      userId: (data['user_id'] as num).toInt(),
      username: data['username'] as String? ?? '',
      displayName: data['display_name'] as String? ?? '',
      baseUrl: baseUrl,
      expiresIn: data['expires_in'] is num ? (data['expires_in'] as num).toInt() : null,
    );
  }
}
