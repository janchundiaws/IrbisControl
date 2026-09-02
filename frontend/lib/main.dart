import 'package:flutter/material.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/views/screens/login_screen.dart';
import 'package:frontend/views/screens/dashboard_screen.dart';
import 'package:frontend/views/screens/user_registration_screen.dart';
import 'package:frontend/core/constants/app_constants.dart';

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
    final authController = AuthController();
    
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      // Redirige al Dashboard si ya tiene sesión guardada, de lo contrario al Login
      initialRoute: authController.isAuthenticated ? '/dashboard' : '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/register': (context) => const UserRegistrationScreen(),
      },
    );
  }
}
