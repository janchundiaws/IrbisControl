import 'package:flutter/material.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/routes/app_routes.dart';

void main() async {
  // Asegura la inicialización de canales nativos (necesario para SharedPreferences)
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar controlador de autenticación (restaura la sesión JWT guardada)
  final authController = AuthController();
  await authController.init();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      navigatorKey: AppRoutes.navigatorKey,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onGenerateInitialRoutes: AppRoutes.onGenerateInitialRoutes,
      onUnknownRoute: AppRoutes.onUnknownRoute,
    );
  }
}
