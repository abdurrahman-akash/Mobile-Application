import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/expenses_data_source.dart';
import '../domain/entities/expense_transaction.dart';

final expensesDataSourceProvider = Provider<ExpensesDataSource>((ref) {
  return ExpensesDataSource(
    ref.watch(dioProvider),
    ref.watch(authTokenStoreProvider),
  );
});

final expensesRateProvider = FutureProvider<double>((ref) {
  return ref.watch(expensesDataSourceProvider).getUsdToBdtRate();
});

final expenseCategoriesProvider = FutureProvider<List<ExpenseCategoryOption>>((
  ref,
) {
  return ref.watch(expensesDataSourceProvider).listExpenseCategories();
});

final expenseTransactionsProvider =
    FutureProvider.family<List<ExpenseTransaction>, DateTime>((ref, month) {
      final startDate = DateTime(month.year, month.month, 1);
      final endDate = DateTime(month.year, month.month + 1, 0, 23, 59, 59, 999);
      return ref.watch(expensesDataSourceProvider).listExpenseTransactions(
        startDate: startDate,
        endDate: endDate,
      );
    });
