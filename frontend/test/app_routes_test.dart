import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/routes/app_routes.dart';

void main() {
  group('AppRoutes Centralized Route Guard Tests', () {
    test('Unauthenticated user cannot access protected routes (redirects to /login)', () {
      // Intento de entrar a /dashboard sin estar autenticado
      final dashboardRoute = AppRoutes.resolveRoute(
        AppRoutes.dashboard,
        isAuthenticated: false,
      );
      expect(dashboardRoute, equals(AppRoutes.login));

      // Intento de entrar a /register sin estar autenticado
      final registerRoute = AppRoutes.resolveRoute(
        AppRoutes.register,
        isAuthenticated: false,
      );
      expect(registerRoute, equals(AppRoutes.login));
    });

    test('Authenticated user cannot open login screen (redirects to /dashboard)', () {
      // Intento de entrar a /login estando ya logueado
      final loginRoute = AppRoutes.resolveRoute(
        AppRoutes.login,
        isAuthenticated: true,
      );
      expect(loginRoute, equals(AppRoutes.dashboard));
    });

    test('Authenticated user can access protected routes', () {
      // Acceso a /dashboard estando autenticado
      final dashboardRoute = AppRoutes.resolveRoute(
        AppRoutes.dashboard,
        isAuthenticated: true,
      );
      expect(dashboardRoute, equals(AppRoutes.dashboard));

      // Acceso a /register estando autenticado
      final registerRoute = AppRoutes.resolveRoute(
        AppRoutes.register,
        isAuthenticated: true,
      );
      expect(registerRoute, equals(AppRoutes.register));
    });

    test('Unauthenticated user can access login screen', () {
      final loginRoute = AppRoutes.resolveRoute(
        AppRoutes.login,
        isAuthenticated: false,
      );
      expect(loginRoute, equals(AppRoutes.login));
    });

    test('Root route ("/") and null resolve correctly based on auth state', () {
      // Si está autenticado, "/" lleva al Dashboard
      expect(
        AppRoutes.resolveRoute('/', isAuthenticated: true),
        equals(AppRoutes.dashboard),
      );
      expect(
        AppRoutes.resolveRoute(null, isAuthenticated: true),
        equals(AppRoutes.dashboard),
      );

      // Si no está autenticado, "/" lleva al Login
      expect(
        AppRoutes.resolveRoute('/', isAuthenticated: false),
        equals(AppRoutes.login),
      );
      expect(
        AppRoutes.resolveRoute(null, isAuthenticated: false),
        equals(AppRoutes.login),
      );
    });

    test('Unknown routes redirect safely based on auth state', () {
      expect(
        AppRoutes.resolveRoute('/ruta-inexistente', isAuthenticated: false),
        equals(AppRoutes.login),
      );
      expect(
        AppRoutes.resolveRoute('/ruta-inexistente', isAuthenticated: true),
        equals(AppRoutes.dashboard),
      );
    });

    test('New routes are protected by default (Secure by Default)', () {
      // Simulando una nueva pantalla agregada en el futuro
      final nuevaRutaConfig = AppRouteConfig(
        builder: (_) => const SizedBox.shrink(),
      );

      // Debe ser protegida por defecto
      expect(nuevaRutaConfig.accessType, equals(RouteAccessType.protected));
    });
  });
}
