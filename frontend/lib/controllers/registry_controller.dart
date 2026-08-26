import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/models/api_response.dart';
import 'package:frontend/models/registry_model.dart';
import 'package:frontend/controllers/auth_controller.dart';

class RegistryController extends ChangeNotifier {
  static final RegistryController _instance = RegistryController._internal();
  factory RegistryController() => _instance;
  RegistryController._internal();

  bool _isLoading = false;
  RegistryModel? _currentRegistry;

  bool get isLoading => _isLoading;
  RegistryModel? get currentRegistry => _currentRegistry;

  // Crea un nuevo registro
  Future<ApiResponse> createRegistry(Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}/registros'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        _currentRegistry = RegistryModel.fromJson(apiResponse.data);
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

  // Obtiene el registro de un usuario específico
  Future<ApiResponse> getRegistry(String usuarioId) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/registros/$usuarioId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        _currentRegistry = RegistryModel.fromJson(apiResponse.data);
      } else {
        _currentRegistry = null;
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

  // Actualiza el registro de un usuario específico
  Future<ApiResponse> updateRegistry(String usuarioId, Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await http.put(
        Uri.parse('${AppConstants.baseUrl}/registros/$usuarioId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        _currentRegistry = RegistryModel.fromJson(apiResponse.data);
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
}
