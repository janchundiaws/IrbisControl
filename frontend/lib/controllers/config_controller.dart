import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/models/api_response.dart';
import 'package:frontend/models/config_model.dart';
import 'package:frontend/controllers/auth_controller.dart';

class ConfigController extends ChangeNotifier {
  static final ConfigController _instance = ConfigController._internal();
  factory ConfigController() => _instance;
  ConfigController._internal();

  final ApiClient _client = ApiClient();
  bool _isLoading = false;
  ConfigModel? _currentConfig;

  bool get isLoading => _isLoading;
  ConfigModel? get currentConfig => _currentConfig;

  // Obtiene la configuración de reportes
  Future<ApiResponse> getConfig([String? usuarioId]) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.get(
        Uri.parse('${AppConstants.baseUrl}/configuracion'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        _currentConfig = ConfigModel.fromJson(apiResponse.data);
      } else {
        _currentConfig = null;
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

  // Actualiza la configuración de reportes
  Future<ApiResponse> updateConfig({
    Map<String, dynamic>? reporte1,
    Map<String, dynamic>? reporte2,
    Map<String, dynamic>? reporte3,
    num? cantidadHoras,
  }) async {
    _isLoading = true;
    notifyListeners();
    
    final token = AuthController().token;
    try {
      final response = await _client.put(
        Uri.parse('${AppConstants.baseUrl}/configuracion'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          if (reporte1 != null) 'reporte_1': reporte1,
          if (reporte2 != null) 'reporte_2': reporte2,
          if (reporte3 != null) 'reporte_3': reporte3,
          if (cantidadHoras != null) 'cantidad_horas': cantidadHoras,
        }),
      );
      
      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
      if (apiResponse.success && apiResponse.data != null) {
        _currentConfig = ConfigModel.fromJson(apiResponse.data);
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
