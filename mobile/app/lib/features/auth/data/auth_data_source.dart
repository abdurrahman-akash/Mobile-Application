import 'package:dio/dio.dart';

import '../domain/entities/auth_result.dart';
import 'auth_constants.dart';
import 'auth_token_store.dart';

class AuthDataSource {
  AuthDataSource(this._dio, this._tokenStore);

  final Dio _dio;
  final AuthTokenStore _tokenStore;

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/auth/login',
        data: {
          'email': email.trim().toLowerCase(),
          'password': password.trim(),
        },
      );

      final result = AuthResult.fromJson(_readDataMap(response.data));
      await _persistTokens(result);
      return result;
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<AuthResult> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/auth/signup',
        data: {
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'password': password.trim(),
        },
      );

      final result = AuthResult.fromJson(_readDataMap(response.data));
      await _persistTokens(result);
      return result;
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<AuthResult> refreshToken() async {
    final refreshToken = await _tokenStore.readRefreshToken();
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      throw Exception('Refresh token is missing. Please login again.');
    }

    try {
      final response = await _dio.post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      final result = AuthResult.fromJson(_readDataMap(response.data));
      await _persistTokens(result);
      return result;
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<AuthUser> me() async {
    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken == null || accessToken.trim().isEmpty) {
      throw Exception('Access token is missing. Please login first.');
    }

    try {
      final response = await _dio.get<dynamic>(
        '/auth/me',
        options: Options(
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        ),
      );

      return AuthUser.fromJson(_readDataMap(response.data));
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> logout() async {
    final accessToken = await _tokenStore.readAccessToken();

    try {
      if (accessToken != null && accessToken.trim().isNotEmpty) {
        await _dio.post<dynamic>(
          '/auth/logout',
          options: Options(
            headers: {
              'Authorization': 'Bearer $accessToken',
            },
          ),
        );
      }
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) {
        throw Exception(_extractErrorMessage(error));
      }
    } finally {
      await _tokenStore.clearTokens();
    }
  }

  Future<void> _persistTokens(AuthResult result) async {
    final accessToken = result.accessToken;
    final refreshToken = result.refreshToken;
    if (accessToken == null || refreshToken == null) {
      return;
    }

    await _tokenStore.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  Map<String, dynamic> _readDataMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(AuthStrings.genericError);
  }

  String _extractErrorMessage(DioException error) {
    final payload = error.response?.data;
    if (payload is Map<String, dynamic>) {
      final message = payload['message'];

      if (message is List) {
        final formatted = message.map((item) => item.toString()).join(', ');
        if (formatted.isNotEmpty) {
          return formatted;
        }
      }

      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString();
      }
    }

    if (payload is Map) {
      final dynamic message = payload['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }

    return AuthStrings.genericError;
  }
}
