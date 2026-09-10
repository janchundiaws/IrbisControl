import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/models/api_response.dart';
import 'package:frontend/models/tipo_model.dart';
import 'package:frontend/models/plc_model.dart';
import 'package:frontend/controllers/auth_controller.dart';

class TypePLCController extends ChangeNotifier {
  static final TypePLCController _instance = TypePLCController._internal();
  factory TypePLCController() => _instance;
  TypePLCController._internal();

  final ApiClient _client = ApiClient();
  bool _isLoading = false;
  List<TipoModel> _tipos = [];
  List<PLCModel> _plcs = [];
  String? _currentUserId;

  bool get isLoading => _isLoading;
  List<TipoModel> get tipos => _tipos;
  List<PLCModel> get plcs => _plcs;
  String? get currentUserId => _currentUserId;

  Map<String, String> get _headers {
    final token = AuthController().token;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Carga paralela de Tipos y PLCs del usuario
  Future<void> loadDataForUser(String usuarioId) async {
    _currentUserId = usuarioId;
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Obtener tipos del usuario
      final typeUri = Uri.parse('${AppConstants.baseUrl}/tipos?usuario_id=$usuarioId');
      final typeRes = await _client.get(typeUri, headers: _headers);
      final typeJson = jsonDecode(utf8.decode(typeRes.bodyBytes));
      
      if (typeJson['success'] == true && typeJson['data'] is List) {
        _tipos = (typeJson['data'] as List).map((i) => TipoModel.fromJson(i)).toList();
      } else {
        _tipos = [];
      }

      final tipoIds = _tipos.map((t) => t.id).toSet();

      // 2. Obtener PLCs asociados a esos tipos
      final plcUri = Uri.parse('${AppConstants.baseUrl}/plcs');
      final plcRes = await _client.get(plcUri, headers: _headers);
      final plcJson = jsonDecode(utf8.decode(plcRes.bodyBytes));

      if (plcJson['success'] == true && plcJson['data'] is List) {
        final allPlcs = (plcJson['data'] as List).map((i) => PLCModel.fromJson(i)).toList();
        // Filtrar PLCs que pertenecen a los tipos de este usuario
        _plcs = allPlcs.where((p) => tipoIds.contains(p.tipoId)).toList();
      } else {
        _plcs = [];
      }
    } catch (e) {
      debugPrint('Error en loadDataForUser: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==========================================
  // OPERACIONES DE TIPOS
  // ==========================================

  Future<ApiResponse> createType(Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/tipos'),
        headers: _headers,
        body: jsonEncode(data),
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      if (apiResponse.success && _currentUserId != null) {
        await loadDataForUser(_currentUserId!);
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error al conectar con el servidor: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ApiResponse> updateType(String tipoId, Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _client.put(
        Uri.parse('${AppConstants.baseUrl}/tipos/$tipoId'),
        headers: _headers,
        body: jsonEncode(data),
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      if (apiResponse.success && _currentUserId != null) {
        await loadDataForUser(_currentUserId!);
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error al conectar con el servidor: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ApiResponse> deleteType(String tipoId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _client.delete(
        Uri.parse('${AppConstants.baseUrl}/tipos/$tipoId'),
        headers: _headers,
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      if (apiResponse.success && _currentUserId != null) {
        await loadDataForUser(_currentUserId!);
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error al conectar con el servidor: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==========================================
  // OPERACIONES DE PLCS
  // ==========================================

  Future<ApiResponse> createPlc(Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/plcs'),
        headers: _headers,
        body: jsonEncode(data),
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      if (apiResponse.success && _currentUserId != null) {
        await loadDataForUser(_currentUserId!);
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error al conectar con el servidor: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ApiResponse> updatePlc(String plcId, Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _client.put(
        Uri.parse('${AppConstants.baseUrl}/plcs/$plcId'),
        headers: _headers,
        body: jsonEncode(data),
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      if (apiResponse.success && _currentUserId != null) {
        await loadDataForUser(_currentUserId!);
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error al conectar con el servidor: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ApiResponse> deletePlc(String plcId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _client.delete(
        Uri.parse('${AppConstants.baseUrl}/plcs/$plcId'),
        headers: _headers,
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      if (apiResponse.success && _currentUserId != null) {
        await loadDataForUser(_currentUserId!);
      }
      return apiResponse;
    } catch (e) {
      return ApiResponse(
        success: false,
        codigo: 500,
        mensaje: 'Error al conectar con el servidor: $e',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
