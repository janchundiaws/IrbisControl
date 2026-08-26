import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/models/api_response.dart';
import 'package:frontend/models/user_model.dart';

class AuthController extends ChangeNotifier {
  // Patrón Singleton para mantener un único estado de sesión
  static final AuthController _instance = AuthController._internal();
  factory AuthController() => _instance;
  AuthController._internal();

  UserModel? _currentUser;
  String? _token;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null;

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
      final response = await http.post(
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
    String tipo,
    String password,
  ) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'apellido': apellido,
          'cedula': cedula,
          'tipo': tipo,
          'password': password,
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

  // Cierra la sesión activa
  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('current_user');
    notifyListeners();
  }

  // Obtiene los datos del usuario logueado usando el token JWT
  Future<void> _fetchProfile() async {
    if (_token == null) return;
    try {
      final response = await http.get(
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
