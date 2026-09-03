import 'package:flutter/material.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/views/login_screen.dart';
import 'package:frontend/views/dashboard_screen.dart';
import 'package:frontend/views/user_registration_screen.dart';

/// Define el nivel de acceso permitido para cada ruta del aplicativo.
enum RouteAccessType {
  /// Accesible exclusivamente cuando el usuario NO está autenticado (ej: Login).
  /// Si un usuario ya logueado intenta acceder, será redirigido al Dashboard.
  guestOnly,

  /// Requiere autenticación obligatoria (nivel por defecto: "Secure by Default").
  /// Si un usuario no autenticado intenta ingresar, será redirigido al Login.
  protected,

  /// Accesible tanto por usuarios autenticados como no autenticados.
  public,
}

/// Configuración individual de una ruta registrada en la aplicación.
class AppRouteConfig {
  /// Constructor del widget asociado a la ruta.
  final Widget Function(BuildContext context) builder;

  /// Nivel de acceso requerido. Por defecto es [RouteAccessType.protected].
  final RouteAccessType accessType;

  const AppRouteConfig({
    required this.builder,
    this.accessType = RouteAccessType.protected,
  });
}

/// Administrador centralizado de rutas, navegación y validación de sesiones (Route Guard).
class AppRoutes {
  AppRoutes._();

  // ---------------------------------------------------------------------------
  // Constantes de Rutas
  // ---------------------------------------------------------------------------
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String register = '/register';

  /// Ruta inicial por defecto para usuarios autenticados.
  static const String authenticatedInitial = dashboard;

  /// Ruta inicial por defecto para usuarios no autenticados.
  static const String unauthenticatedInitial = login;

  /// Clave global del navegador para control centralizado de navegación.
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  // ---------------------------------------------------------------------------
  // Registro Centralizado de Rutas
  //
  // Para agregar una nueva pantalla:
  // 1. Define la constante arriba (ej: static const String reportes = '/reportes';)
  // 2. Agrega una entrada aquí:
  //    reportes: AppRouteConfig(builder: (_) => const ReportesScreen()),
  //    (Automáticamente será protegida por defecto).
  // ---------------------------------------------------------------------------
  static final Map<String, AppRouteConfig> routes = {
    login: AppRouteConfig(
      builder: (context) => const LoginScreen(),
      accessType: RouteAccessType.guestOnly,
    ),
    dashboard: AppRouteConfig(
      builder: (context) => const DashboardScreen(),
      accessType: RouteAccessType.protected,
    ),
    register: AppRouteConfig(
      builder: (context) => const UserRegistrationScreen(),
      accessType: RouteAccessType.protected,
    ),
  };

  // ---------------------------------------------------------------------------
  // Lógica Central de Validación y Redirección
  // ---------------------------------------------------------------------------

  /// Resuelve la ruta efectiva según el nombre solicitado y el estado de autenticación.
  /// 
  /// - Si el usuario está autenticado e intenta ir a una ruta `guestOnly` (ej: /login),
  ///   se redirige a [authenticatedInitial] (/dashboard).
  /// - Si el usuario NO está autenticado e intenta ir a una ruta `protected` (ej: /dashboard),
  ///   se redirige a [unauthenticatedInitial] (/login).
  /// - Si la ruta solicitada no existe, redirige según el estado de autenticación.
  static String resolveRoute(String? requestedRoute, {bool? isAuthenticated}) {
    final auth = isAuthenticated ?? AuthController().isAuthenticated;
    final target = (requestedRoute == null || requestedRoute.isEmpty || requestedRoute == '/')
        ? (auth ? authenticatedInitial : unauthenticatedInitial)
        : requestedRoute;

    final config = routes[target];

    // Ruta desconocida o no registrada
    if (config == null) {
      return auth ? authenticatedInitial : unauthenticatedInitial;
    }

    switch (config.accessType) {
      case RouteAccessType.guestOnly:
        // Usuario logueado no puede ingresar a rutas de invitado (Login)
        if (auth) {
          return authenticatedInitial;
        }
        return target;

      case RouteAccessType.protected:
        // Usuario no autenticado no puede ingresar a rutas protegidas
        if (!auth) {
          return unauthenticatedInitial;
        }
        return target;

      case RouteAccessType.public:
        return target;
    }
  }

  /// Generador centralizado de rutas para MaterialApp ([MaterialApp.onGenerateRoute]).
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final effectiveRouteName = resolveRoute(settings.name);
    final config = routes[effectiveRouteName] ?? routes[unauthenticatedInitial]!;

    return MaterialPageRoute(
      settings: RouteSettings(
        name: effectiveRouteName,
        arguments: settings.arguments,
      ),
      builder: (context) => RouteGuard(
        routeName: effectiveRouteName,
        child: config.builder(context),
      ),
    );
  }

  /// Generador de rutas iniciales ([MaterialApp.onGenerateInitialRoutes]).
  /// 
  /// Maneja deep-links y recargas directas en la barra de direcciones de Flutter Web,
  /// garantizando que la URL del navegador se sincronice adecuadamente si ocurre
  /// una redirección.
  static List<Route<dynamic>> onGenerateInitialRoutes(String initialRouteName) {
    final effectiveRouteName = resolveRoute(initialRouteName);

    // Sincronizar la barra de URL del navegador en Web si hubo redirección
    if (effectiveRouteName != initialRouteName) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigatorKey.currentState?.pushReplacementNamed(effectiveRouteName);
      });
    }

    final config = routes[effectiveRouteName] ?? routes[unauthenticatedInitial]!;

    return [
      MaterialPageRoute(
        settings: RouteSettings(name: effectiveRouteName),
        builder: (context) => RouteGuard(
          routeName: effectiveRouteName,
          child: config.builder(context),
        ),
      ),
    ];
  }

  /// Manejador de rutas desconocidas ([MaterialApp.onUnknownRoute]).
  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    final auth = AuthController().isAuthenticated;
    final fallbackRoute = auth ? authenticatedInitial : unauthenticatedInitial;
    final config = routes[fallbackRoute]!;

    return MaterialPageRoute(
      settings: RouteSettings(name: fallbackRoute),
      builder: (context) => RouteGuard(
        routeName: fallbackRoute,
        child: config.builder(context),
      ),
    );
  }
}

/// Widget de protección en tiempo real que envuelve cada pantalla generada.
/// 
/// Escucha los cambios de [AuthController] (ej. cierre de sesión o token revocado)
/// y redirige inmediatamente al usuario si pierde los permisos sobre la ruta activa.
class RouteGuard extends StatelessWidget {
  final String routeName;
  final Widget child;

  const RouteGuard({
    super.key,
    required this.routeName,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final config = AppRoutes.routes[routeName];

    // Si la ruta no es protegida, se renderiza directamente
    if (config == null || config.accessType != RouteAccessType.protected) {
      return child;
    }

    return ListenableBuilder(
      listenable: AuthController(),
      builder: (context, _) {
        final isAuthenticated = AuthController().isAuthenticated;

        // Si la sesión se cierra mientras está en una ruta protegida, expulsar al Login
        if (!isAuthenticated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.unauthenticatedInitial,
                (route) => false,
              );
            }
          });
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return child;
      },
    );
  }
}
