import 'package:dio/dio.dart';

import '../../auth/data/auth_constants.dart';
import '../../auth/data/auth_token_store.dart';
import '../domain/entities/budget_item.dart';

class BudgetsDataSource {
  BudgetsDataSource(this._dio, this._tokenStore);

  final Dio _dio;
  final AuthTokenStore _tokenStore;

  Future<List<BudgetItem>> listBudgets(BudgetMode mode) async {
    final headers = await _authHeaders();

    try {
      final response = await _dio.get<dynamic>(
        '/budgets',
        queryParameters: {
          'type': mode == BudgetMode.saving ? 'saving' : 'expense',
        },
        options: Options(headers: headers),
      );

      final raw = response.data;
      if (raw is! List) {
        return <BudgetItem>[];
      }

      return raw
          .whereType<Map>()
          .map((item) => BudgetItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<List<BudgetCategoryOption>> listExpenseCategories() async {
    final headers = await _authHeaders();

    try {
      final response = await _dio.get<dynamic>(
        '/categories',
        options: Options(headers: headers),
      );

      final raw = response.data;
      if (raw is! List) {
        return <BudgetCategoryOption>[];
      }

      return raw
          .whereType<Map>()
          .map((item) =>
              BudgetCategoryOption.fromJson(Map<String, dynamic>.from(item)))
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

  Future<void> createBudget({
    required BudgetMode mode,
    required String name,
    required double amountUsd,
    required DateTime periodStart,
    required DateTime periodEnd,
    String? categoryId,
  }) async {
    final headers = await _authHeaders();

    try {
      await _dio.post<dynamic>(
        '/budgets',
        data: {
          'type': mode == BudgetMode.saving ? 'saving' : 'expense',
          'name': name.trim(),
          'amount': amountUsd,
          'periodStart': periodStart.toIso8601String(),
          'periodEnd': periodEnd.toIso8601String(),
          if (mode == BudgetMode.expense &&
              categoryId != null &&
              categoryId.trim().isNotEmpty)
            'categoryId': categoryId,
        },
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> updateBudget({
    required String id,
    required BudgetMode mode,
    required String name,
    required double amountUsd,
    required DateTime periodStart,
    required DateTime periodEnd,
    String? categoryId,
  }) async {
    final headers = await _authHeaders();

    try {
      await _dio.patch<dynamic>(
        '/budgets/$id',
        data: {
          'type': mode == BudgetMode.saving ? 'saving' : 'expense',
          'name': name.trim(),
          'amount': amountUsd,
          'periodStart': periodStart.toIso8601String(),
          'periodEnd': periodEnd.toIso8601String(),
          if (mode == BudgetMode.expense)
            'categoryId': (categoryId == null || categoryId.trim().isEmpty)
                ? null
                : categoryId,
        },
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<void> deleteBudget(String id) async {
    final headers = await _authHeaders();

    try {
      await _dio.delete<dynamic>(
        '/budgets/$id',
        options: Options(headers: headers),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<BudgetSummary> getBudgetSummary(String id) async {
    final headers = await _authHeaders();

    try {
      final response = await _dio.get<dynamic>(
        '/budgets/$id/summary',
        options: Options(headers: headers),
      );
      final map = _readDataMap(response.data);
      return BudgetSummary.fromJson(map);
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
