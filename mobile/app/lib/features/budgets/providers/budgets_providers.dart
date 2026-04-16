import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/budgets_data_source.dart';
import '../domain/entities/budget_item.dart';

final budgetsDataSourceProvider = Provider<BudgetsDataSource>((ref) {
  return BudgetsDataSource(
    ref.watch(dioProvider),
    ref.watch(authTokenStoreProvider),
  );
});

final budgetModeFilterProvider = StateProvider<BudgetMode>((
  ref,
) => BudgetMode.expense);

final budgetsRateProvider = FutureProvider<double>((ref) {
  return ref.watch(budgetsDataSourceProvider).getUsdToBdtRate();
});

final expenseCategoriesProvider = FutureProvider<List<BudgetCategoryOption>>((
  ref,
) {
  return ref.watch(budgetsDataSourceProvider).listExpenseCategories();
});

final budgetsListProvider = FutureProvider<List<BudgetItem>>((ref) {
  final mode = ref.watch(budgetModeFilterProvider);
  return ref.watch(budgetsDataSourceProvider).listBudgets(mode);
});
