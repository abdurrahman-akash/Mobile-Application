import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/auth_token_store.dart';

const _hasSeenOnboardingKey = 'app.hasSeenOnboarding';

class AppSessionState {
  const AppSessionState({
    required this.isBootstrapping,
    required this.hasSeenOnboarding,
    required this.isAuthenticated,
  });

  final bool isBootstrapping;
  final bool hasSeenOnboarding;
  final bool isAuthenticated;

  AppSessionState copyWith({
    bool? isBootstrapping,
    bool? hasSeenOnboarding,
    bool? isAuthenticated,
  }) {
    return AppSessionState(
      isBootstrapping: isBootstrapping ?? this.isBootstrapping,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }

  static const initial = AppSessionState(
    isBootstrapping: true,
    hasSeenOnboarding: false,
    isAuthenticated: false,
  );
}

class AppSessionNotifier extends StateNotifier<AppSessionState> {
  AppSessionNotifier(this._tokenStore) : super(AppSessionState.initial) {
    bootstrap();
  }

  final AuthTokenStore _tokenStore;

  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool(_hasSeenOnboardingKey) ?? false;
    final accessToken = await _tokenStore.readAccessToken();

    state = state.copyWith(
      isBootstrapping: false,
      hasSeenOnboarding: hasSeenOnboarding,
      isAuthenticated: accessToken?.isNotEmpty ?? false,
    );
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasSeenOnboardingKey, true);
    state = state.copyWith(hasSeenOnboarding: true);
  }

  void markAuthenticated() {
    state = state.copyWith(isAuthenticated: true);
  }

  void markLoggedOut() {
    state = state.copyWith(isAuthenticated: false);
  }
}

final appSessionProvider =
    StateNotifierProvider<AppSessionNotifier, AppSessionState>((ref) {
      return AppSessionNotifier(AuthTokenStore());
    });
