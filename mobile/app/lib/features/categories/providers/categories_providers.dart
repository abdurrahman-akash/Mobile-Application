import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/categories_data_source.dart';
import '../domain/entities/category_item.dart';

final categoriesDataSourceProvider = Provider<CategoriesDataSource>((ref) {
  return CategoriesDataSource(
    ref.watch(dioProvider),
    ref.watch(authTokenStoreProvider),
  );
});

final categoriesTypeFilterProvider = StateProvider<String>((ref) => 'expense');

final categoriesListProvider = FutureProvider<List<CategoryItem>>((ref) {
  final type = ref.watch(categoriesTypeFilterProvider);
  return ref.watch(categoriesDataSourceProvider).listCategories(type: type);
});
