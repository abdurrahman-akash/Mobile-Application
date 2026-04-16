import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/dashboard_data_source.dart';
import '../domain/entities/dashboard_analytics.dart';

final dashboardDataSourceProvider = Provider<DashboardDataSource>((ref) {
  return DashboardDataSource(
    ref.watch(dioProvider),
    ref.watch(authTokenStoreProvider),
  );
});

final dashboardOverviewProvider = FutureProvider<DashboardOverview>((ref) {
  return ref.watch(dashboardDataSourceProvider).getOverview();
});
