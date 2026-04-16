import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_data_source.dart';
import '../data/auth_repository_impl.dart';
import '../data/auth_token_store.dart';
import '../domain/repositories/auth_repository.dart';

final dioProvider = Provider<Dio>((ref) {
  return createApiClient();
});

final authTokenStoreProvider = Provider<AuthTokenStore>((ref) {
  return AuthTokenStore();
});

final authDataSourceProvider = Provider<AuthDataSource>((ref) {
  return AuthDataSource(
    ref.watch(dioProvider),
    ref.watch(authTokenStoreProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authDataSourceProvider));
});
