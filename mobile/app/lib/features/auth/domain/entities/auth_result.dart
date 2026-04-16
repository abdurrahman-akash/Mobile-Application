class AuthUser {
  const AuthUser({required this.id, required this.name, required this.email});

  final String id;
  final String name;
  final String email;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: _readString(json['id']),
      name: _readString(json['name']),
      email: _readString(json['email']),
    );
  }
}

class AuthResult {
  const AuthResult({
    required this.message,
    this.accessToken,
    this.refreshToken,
    this.user,
  });

  final String message;
  final String? accessToken;
  final String? refreshToken;
  final AuthUser? user;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];

    return AuthResult(
      message: _readString(json['message']),
      accessToken: _readNullableString(json['accessToken']),
      refreshToken: _readNullableString(json['refreshToken']),
      user: userJson is Map<String, dynamic>
          ? AuthUser.fromJson(userJson)
          : userJson is Map
          ? AuthUser.fromJson(Map<String, dynamic>.from(userJson))
          : null,
    );
  }
}

String _readString(dynamic value) {
  if (value == null) {
    return '';
  }
  return value.toString();
}

String? _readNullableString(dynamic value) {
  if (value == null) {
    return null;
  }
  final normalized = value.toString().trim();
  if (normalized.isEmpty) {
    return null;
  }
  return normalized;
}
