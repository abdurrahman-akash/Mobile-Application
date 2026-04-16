import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/repositories/auth_repository.dart';
import 'auth_providers.dart';
import 'auth_state.dart';

class LoginNotifier extends StateNotifier<AuthState> {
  LoginNotifier(this._repository) : super(AuthState.initial);

  final AuthRepository _repository;

  Future<void> login({required String email, required String password}) async {
    if (state.isLoading) {
      return;
    }

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final result = await _repository.login(email: email, password: password);
      state = state.copyWith(
        isLoading: false,
        successMessage: result.message,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.toString().replaceFirst('Exception: ', ''),
        clearSuccess: true,
      );
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }
}

final loginNotifierProvider = StateNotifierProvider<LoginNotifier, AuthState>((
  ref,
) {
  return LoginNotifier(ref.watch(authRepositoryProvider));
});
