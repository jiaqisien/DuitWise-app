import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/authentication/application/authentication_providers.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../features/authentication/presentation/registration_screen.dart';
import '../features/authentication/presentation/screens/authentication_loading_screen.dart';
import '../features/navigation/presentation/main_navigation_screen.dart';

abstract final class AppRoutes {
  static const loading = '/loading';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authenticationState = ref.watch(authenticationStateProvider);

  return GoRouter(
    initialLocation: AppRoutes.loading,
    redirect: (context, state) {
      final currentLocation = state.matchedLocation;
      final isAuthenticationPage =
          currentLocation == AppRoutes.login ||
          currentLocation == AppRoutes.register;

      if (authenticationState.isLoading) {
        return currentLocation == AppRoutes.loading ? null : AppRoutes.loading;
      }

      if (authenticationState.hasError) {
        return isAuthenticationPage ? null : AppRoutes.login;
      }

      final isSignedIn = authenticationState.value != null;

      if (!isSignedIn) {
        return isAuthenticationPage ? null : AppRoutes.login;
      }

      if (currentLocation == AppRoutes.loading || isAuthenticationPage) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.loading,
        builder: (context, state) => const AuthenticationLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegistrationScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const MainNavigationScreen(),
      ),
    ],
  );
});
