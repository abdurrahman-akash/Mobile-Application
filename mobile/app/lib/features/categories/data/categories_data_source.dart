import 'package:dio/dio.dart';

import '../../auth/data/auth_constants.dart';
import '../../auth/data/auth_token_store.dart';
import '../domain/entities/category_item.dart';

class CategoriesDataSource {
  CategoriesDataSource(this._dio, this._tokenStore);

  final Dio _dio;
  final AuthTokenStore _tokenStore;

  Future<List<CategoryItem>> listCategories({String? type}) async {
    final headers = await _authHeaders();

    try {
      final response = await _dio.get<dynamic>(
        '/categories',
        options: Options(headers: headers),
      );

      final raw = response.data;
      if (raw is! List) {
        return <CategoryItem>[];
      }

      final items = raw
          .whereType<Map>()
          .map((item) => CategoryItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);

      if (type == null || type.trim().isEmpty) {
        return items;
      }

      return items.where((item) => item.type == type).toList(growable: false);
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> createCategory({
    required String name,
    required String type,
    String? icon,
    String? color,
  }) async {
    final headers = await _authHeaders();

    try {
      await _dio.post<dynamic>(
        '/categories',
        data: {
          'name': name.trim(),
          'type': type,
          if (icon != null && icon.trim().isNotEmpty) 'icon': icon.trim(),
          if (color != null && color.trim().isNotEmpty) 'color': color.trim(),
        },
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> updateCategory({
    required String id,
    required String name,
    required String type,
    String? icon,
    String? color,
  }) async {
    final headers = await _authHeaders();

    try {
      await _dio.patch<dynamic>(
        '/categories/$id',
        data: {
          'name': name.trim(),
          'type': type,
          'icon': (icon ?? '').trim(),
          'color': (color ?? '').trim(),
        },
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> deleteCategory(String id) async {
    final headers = await _authHeaders();

    try {
      await _dio.delete<dynamic>(
        '/categories/$id',
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<Map<String, String>> _authHeaders() async {
    final token = await _tokenStore.readAccessToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Access token is missing. Please login first.');
    }

    return {
      'Authorization': 'Bearer $token',
    };
  }

  String _extractErrorMessage(DioException error) {
    final payload = error.response?.data;
    if (payload is Map<String, dynamic>) {
      final message = payload['message'];
      if (message is List) {
        final joined = message.map((item) => item.toString()).join(', ');
        if (joined.isNotEmpty) {
          return joined;
        }
      }
      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString();
      }
    }
    return AuthStrings.genericError;
  }
}
