import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/models/api_response.dart';
import 'package:frontend/models/registry_model.dart';
import 'package:frontend/controllers/auth_controller.dart';

class RegistryController extends ChangeNotifier {
  static final RegistryController _instance = RegistryController._internal();
  factory RegistryController() => _instance;
  RegistryController._internal();

  final ApiClient _client = ApiClient();
  bool _isLoading = false;
  RegistryModel? _currentRegistry;
  List<RegistryModel> _registries = [];

  bool get isLoading => _isLoading;
  RegistryModel? get currentRegistry => _currentRegistry;
  List<RegistryModel> get registries => _registries;

  // Crea un nuevo registro
  Future<ApiResponse> createRegistry(Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.post(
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

  // Crea una lista de registros (importación masiva)
  Future<ApiResponse> createRegistryList(List<Map<String, dynamic>> payload) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/registros'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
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

  // Limpia los registros cargados en memoria
  void clearRegistries() {
    _registries = [];
    _currentRegistry = null;
    notifyListeners();
  }

  // Obtiene los registros filtrados por el ID del PLC
  Future<ApiResponse> getRegistriesByPlc(String plcId) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.get(
        Uri.parse('${AppConstants.baseUrl}/registros/plc/$plcId'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        if (apiResponse.data is List) {
          final list = apiResponse.data as List;
          _registries = list.map((item) => RegistryModel.fromJson(item)).toList();
          _currentRegistry = _registries.isNotEmpty ? _registries.last : null;
        } else {
          _currentRegistry = RegistryModel.fromJson(apiResponse.data);
          _registries = [_currentRegistry!];
        }
      } else {
        _currentRegistry = null;
        _registries = [];
      }
      return apiResponse;
    } catch (e) {
      _currentRegistry = null;
      _registries = [];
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

  // Obtiene los registro filtrados por el id del usuario 
  Future<ApiResponse> getRegistry(String usuarioId) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.get(
        Uri.parse('${AppConstants.baseUrl}/registros/$usuarioId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        if (apiResponse.data is List) {
          final list = apiResponse.data as List;
          _registries = list.map((item) => RegistryModel.fromJson(item)).toList();
          _currentRegistry = _registries.isNotEmpty ? _registries.last : null;
        } else {
          _currentRegistry = RegistryModel.fromJson(apiResponse.data);
          _registries = [_currentRegistry!];
        }
      } else {
        _currentRegistry = null;
        _registries = [];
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

  // Obtiene los registros filtrados por el id del usuario (como administrador)
  Future<ApiResponse> getRegistryAdmin(String usuarioId) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.get(
        Uri.parse('${AppConstants.baseUrl}/registros/admin/$usuarioId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        if (apiResponse.data is List) {
          final list = apiResponse.data as List;
          _registries = list.map((item) => RegistryModel.fromJson(item)).toList();
          _currentRegistry = _registries.isNotEmpty ? _registries.last : null;
        } else {
          _currentRegistry = RegistryModel.fromJson(apiResponse.data);
          _registries = [_currentRegistry!];
        }
      } else {
        _currentRegistry = null;
        _registries = [];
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

  // Obtiene todos los registros del sistema (para administradores)
  Future<ApiResponse> getAllRegistries() async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.get(
        Uri.parse('${AppConstants.baseUrl}/registros'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null && apiResponse.data is List) {
        final list = apiResponse.data as List;
        _registries = list.map((item) => RegistryModel.fromJson(item)).toList();
      } else {
        _registries = [];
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
      final response = await _client.put(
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

  // Elimina registros por una lista de ids
  Future<ApiResponse> deleteRegistries(List<String> ids) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/registros/eliminar'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'ids': ids}),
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
}
