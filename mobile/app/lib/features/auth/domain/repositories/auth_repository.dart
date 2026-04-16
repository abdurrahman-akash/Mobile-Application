import '../entities/auth_result.dart';

abstract class AuthRepository {
  Future<AuthResult> login({required String email, required String password});

  Future<AuthResult> signup({
    required String name,
    required String email,
    required String password,
  });

  Future<AuthResult> refreshToken();

  Future<AuthUser> me();

  Future<void> logout();
}
