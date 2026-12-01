import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:incidencias_app/features/auth/application/auth_controller.dart';
import 'package:incidencias_app/features/auth/application/auth_state.dart';
import 'package:incidencias_app/features/auth/domain/rol.dart';
import 'package:incidencias_app/features/auth/presentation/login_screen.dart';
import 'package:incidencias_app/features/auth/presentation/splash_screen.dart';
import 'package:incidencias_app/features/incidencias/presentation/screens/crear_incidencia_screen.dart';
import 'package:incidencias_app/features/incidencias/presentation/screens/incidencia_detalle_screen.dart';
import 'package:incidencias_app/features/incidencias/presentation/screens/incidencias_screen.dart';
import 'package:incidencias_app/features/incidencias/presentation/screens/supervisor_tablero_screen.dart';

class RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final initialLocationProvider = Provider<String>((ref) => '/splash');

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen<AuthState>(
    authControllerProvider,
    (previous, next) {
      if (previous?.status != next.status ||
          previous?.usuario?.id != next.usuario?.id ||
          previous?.usuario?.rol != next.usuario?.rol) {
        refreshNotifier.notify();
      }
    },
  );

  final initialLocation = ref.read(initialLocationProvider);

  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.isInitializing) {
        return location == '/splash' ? null : '/splash';
      }

      if (!authState.isAuthenticated) {
        return location == '/login' ? null : '/login';
      }

      final rol = authState.usuario!.rol;

      if (location == '/splash' || location == '/login') {
        return rol.homeRoute;
      }

      if (location == '/tablero' && rol != Rol.supervisor) {
        return '/incidencias';
      }

      if (location == '/incidencias' && rol == Rol.supervisor) {
        return '/tablero';
      }

      if (location == '/incidencias/nueva' && rol != Rol.usuario) {
        return rol.homeRoute;
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/tablero',
        builder: (context, state) => const SupervisorTableroScreen(),
      ),
      GoRoute(
        path: '/incidencias',
        builder: (context, state) => const IncidenciasScreen(),
      ),
      GoRoute(
        path: '/incidencias/nueva',
        builder: (context, state) => const CrearIncidenciaScreen(),
      ),
      GoRoute(
        path: '/incidencias/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return IncidenciaDetalleScreen(incidenciaId: id);
        },
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
