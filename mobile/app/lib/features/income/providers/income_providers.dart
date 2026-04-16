import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/income_data_source.dart';
import '../domain/entities/income_transaction.dart';

final incomeDataSourceProvider = Provider<IncomeDataSource>((ref) {
  return IncomeDataSource(
    ref.watch(dioProvider),
    ref.watch(authTokenStoreProvider),
  );
});

final incomeRateProvider = FutureProvider<double>((ref) {
  return ref.watch(incomeDataSourceProvider).getUsdToBdtRate();
});

final incomeCategoriesProvider = FutureProvider<List<IncomeCategoryOption>>((
  ref,
) {
  return ref.watch(incomeDataSourceProvider).listIncomeCategories();
});

final incomeTransactionsProvider =
    FutureProvider.family<List<IncomeTransaction>, DateTime>((ref, month) {
      final startDate = DateTime(month.year, month.month, 1);
      final endDate = DateTime(month.year, month.month + 1, 0, 23, 59, 59, 999);
      return ref.watch(incomeDataSourceProvider).listIncomeTransactions(
        startDate: startDate,
        endDate: endDate,
      );
    });
