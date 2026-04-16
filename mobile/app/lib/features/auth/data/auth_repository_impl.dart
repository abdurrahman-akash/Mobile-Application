import '../domain/entities/auth_result.dart';
import '../domain/repositories/auth_repository.dart';
import 'auth_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final AuthDataSource _dataSource;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    return _dataSource.login(email: email, password: password);
  }

  @override
  Future<AuthResult> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    return _dataSource.signup(name: name, email: email, password: password);
  }

  @override
  Future<AuthResult> refreshToken() async {
    return _dataSource.refreshToken();
  }

  @override
  Future<AuthUser> me() async {
    return _dataSource.me();
  }

  @override
  Future<void> logout() async {
    await _dataSource.logout();
  }
}
