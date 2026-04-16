import 'package:dio/dio.dart';

import '../../auth/data/auth_token_store.dart';
import '../../auth/data/auth_constants.dart';
import '../domain/entities/dashboard_analytics.dart';

class DashboardDataSource {
  DashboardDataSource(this._dio, this._tokenStore);

  final Dio _dio;
  final AuthTokenStore _tokenStore;

  Future<DashboardOverview> getOverview() async {
    final accessToken = await _readAccessToken();
    final headers = {'Authorization': 'Bearer $accessToken'};

    try {
      final results = await Future.wait([
        _dio.get<dynamic>(
          '/analytics/summary',
          options: Options(headers: headers),
        ),
        _dio.get<dynamic>(
          '/analytics/monthly',
          queryParameters: {'months': 6},
          options: Options(headers: headers),
        ),
        _dio.get<dynamic>(
          '/currency/usd-bdt-rate',
          options: Options(headers: headers),
        ),
      ]);

      final summaryMap = _readDataMap(results[0].data);
      final monthlyMap = _readDataMap(results[1].data);
      final currencyMap = _readDataMap(results[2].data);

      final monthlyItems = monthlyMap['items'];
      final monthly = monthlyItems is List
          ? monthlyItems
                .whereType<Map>()
                .map((item) => MonthlyPoint.fromJson(Map<String, dynamic>.from(item)))
                .toList(growable: false)
          : <MonthlyPoint>[];

      return DashboardOverview(
        summary: DashboardSummary.fromJson(summaryMap),
        monthly: monthly,
        currencyRate: CurrencyRate.fromJson(currencyMap),
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    } catch (_) {
      throw Exception(AuthStrings.genericError);
    }
  }

  Future<String> _readAccessToken() async {
    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken == null || accessToken.trim().isEmpty) {
      throw Exception('Access token is missing. Please login first.');
    }
    return accessToken;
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
