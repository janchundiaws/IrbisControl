import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/routes/app_routes.dart';
import 'package:frontend/models/api_response.dart';
import 'package:frontend/models/user_model.dart';

class AuthController extends ChangeNotifier {
  // Patrón Singleton para mantener un único estado de sesión
  static final AuthController _instance = AuthController._internal();
  factory AuthController() => _instance;
  AuthController._internal();

  final ApiClient _client = ApiClient();
  UserModel? _currentUser;
  String? _token;
  bool _isLoading = false;
  List<UserModel> _users = [];
  bool _isHandlingUnauthorized = false;

  UserModel? get currentUser => _currentUser;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null;
  List<UserModel> get users => _users;

  // Carga sesión persistente inicial
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('jwt_token');
    final userStr = prefs.getString('current_user');
    if (userStr != null) {
      _currentUser = UserModel.fromJson(jsonDecode(userStr));
    }
    notifyListeners();
  }

  // Inicio de sesión
  Future<ApiResponse> login(String cedula, String password) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final response = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'cedula': cedula,
          'password': password,
        }),
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        final token = apiResponse.data['access_token'];
        _token = token;
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', token);
        
        // Obtener el perfil completo del usuario (/auth/me)
        await _fetchProfile();
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error de conexión: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Registro de nuevos usuarios
  Future<ApiResponse> register(
    String nombre,
    String apellido,
    String cedula,
    String password, {
    String? correo,
    String? direccion,
    String? rol,
  }) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final response = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'apellido': apellido,
          'cedula': cedula,
          'password': password,
          if (correo != null) 'correo': correo,
          if (direccion != null) 'direccion': direccion,
          if (rol != null) 'rol': rol,
        }),
      );      
      return ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error de conexión: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Obtiene todos los usuarios
  Future<ApiResponse> getAllUsers() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _client.get(
        Uri.parse('${AppConstants.baseUrl}/auth/usuarios'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null && apiResponse.data is List) {
        final list = apiResponse.data as List;
        _users = list.map((item) => UserModel.fromJson(item)).toList();
      } else {
        _users = [];
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error de conexión: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Modifica un usuario existente
  Future<ApiResponse> updateUser(String userId, Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _client.put(
        Uri.parse('${AppConstants.baseUrl}/auth/usuarios/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode(data),
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        final updated = UserModel.fromJson(apiResponse.data);
        
        // Actualizar el usuario logueado en memoria si se modificó a sí mismo
        if (_currentUser != null && _currentUser!.id == userId) {
          _currentUser = updated;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('current_user', jsonEncode(_currentUser!.toJson()));
        }

        // Actualizar el usuario en la lista
        final index = _users.indexWhere((u) => u.id == userId);
        if (index != -1) {
          _users[index] = updated;
        }
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error de conexión: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Cierra la sesión activa
  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    _users = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('current_user');
    notifyListeners();
  }

  // Manejo centralizado de sesión expirada o no autorizada (401)
  Future<void> handleUnauthorized({String? message}) async {
    if (_isHandlingUnauthorized) return;
    if (_token == null && _currentUser == null) return;

    _isHandlingUnauthorized = true;

    try {
      // 1. Limpiar sesión (token, usuario, SharedPreferences)
      await logout();

      // 2. Redireccionar al Login cerrando todas las rutas previas
      AppRoutes.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );

      // 3. Notificar al usuario mediante un SnackBar
      final context = AppRoutes.navigatorKey.currentContext;
      if (context != null && context.mounted) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger != null) {
          messenger.clearSnackBars();
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                message ?? 'Tu sesión ha expirado o no es válida. Inicia sesión nuevamente.',
                style: const TextStyle(color: AppColors.onPrimary),
              ),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } finally {
      // Breve margen antes de permitir otro manejo para evitar duplicados concurrentes
      Future.delayed(const Duration(seconds: 1), () {
        _isHandlingUnauthorized = false;
      });
    }
  }

  // Obtiene los datos del usuario logueado usando el token JWT
  Future<void> _fetchProfile() async {
    if (_token == null) return;
    try {
      final response = await _client.get(
        Uri.parse('${AppConstants.baseUrl}/auth/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
      );
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        _currentUser = UserModel.fromJson(apiResponse.data);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('current_user', jsonEncode(_currentUser!.toJson()));
      }
    } catch (e) {
      print('Error al obtener perfil del usuario: $e');
    }
  }
}
