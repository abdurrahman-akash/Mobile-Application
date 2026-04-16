import 'package:dio/dio.dart';

import '../../auth/data/auth_constants.dart';
import '../../auth/data/auth_token_store.dart';
import '../domain/entities/expense_transaction.dart';

class ExpensesDataSource {
  ExpensesDataSource(this._dio, this._tokenStore);

  final Dio _dio;
  final AuthTokenStore _tokenStore;

  Future<List<ExpenseTransaction>> listExpenseTransactions({
    required DateTime startDate,
    required DateTime endDate,
    int page = 1,
    int limit = 100,
  }) async {
    final headers = await _authHeaders();

    try {
      final response = await _dio.get<dynamic>(
        '/transactions',
        queryParameters: {
          'type': 'expense',
          'startDate': startDate.toIso8601String(),
          'endDate': endDate.toIso8601String(),
          'page': page,
          'limit': limit,
        },
        options: Options(headers: headers),
      );

      final map = _readDataMap(response.data);
      final items = map['items'];

      if (items is! List) {
        return <ExpenseTransaction>[];
      }

      return items
          .whereType<Map>()
          .map((item) =>
              ExpenseTransaction.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<List<ExpenseCategoryOption>> listExpenseCategories() async {
    final headers = await _authHeaders();

    try {
      final response = await _dio.get<dynamic>(
        '/categories',
        options: Options(headers: headers),
      );

      final items = response.data;
      if (items is! List) {
        return <ExpenseCategoryOption>[];
      }

      return items
          .whereType<Map>()
          .map((item) =>
              ExpenseCategoryOption.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.type == 'expense')
          .toList(growable: false);
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<double> getUsdToBdtRate() async {
    final headers = await _authHeaders();

    try {
      final response = await _dio.get<dynamic>(
        '/currency/usd-bdt-rate',
        options: Options(headers: headers),
      );
      final map = _readDataMap(response.data);
      final rate = map['rate'];
      if (rate is num) {
        return rate.toDouble();
      }
      return double.tryParse(rate?.toString() ?? '') ?? 1;
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> createExpense({
    required double amountUsd,
    required String categoryId,
    required DateTime occurredAt,
    String? note,
  }) async {
    final headers = await _authHeaders();

    try {
      await _dio.post<dynamic>(
        '/transactions',
        data: {
          'type': 'expense',
          'amount': amountUsd,
          'categoryId': categoryId,
          'occurredAt': occurredAt.toIso8601String(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> updateExpense({
    required String id,
    required double amountUsd,
    required String categoryId,
    required DateTime occurredAt,
    String? note,
  }) async {
    final headers = await _authHeaders();

    try {
      await _dio.patch<dynamic>(
        '/transactions/$id',
        data: {
          'type': 'expense',
          'amount': amountUsd,
          'categoryId': categoryId,
          'occurredAt': occurredAt.toIso8601String(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          if (note != null && note.trim().isEmpty) 'note': '',
        },
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> deleteExpense(String id) async {
    final headers = await _authHeaders();

    try {
      await _dio.delete<dynamic>(
        '/transactions/$id',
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
