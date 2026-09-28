import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/controllers/auth_controller.dart';

class DashboardController extends ChangeNotifier {
  static final DashboardController _instance = DashboardController._internal();
  factory DashboardController() => _instance;
  DashboardController._internal();

  final ApiClient _client = ApiClient();
  bool _isLoading = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _devices = [];
  Map<String, dynamic>? _kpis;
  List<Map<String, dynamic>> _distribucion = [];
  List<Map<String, dynamic>> _registrosPorMes = [];
  Map<String, dynamic>? _estadoConexion;
  Map<String, dynamic>? _estadoDispositivos;
  List<Map<String, dynamic>> _estadoDesconexion = [];
  bool _isHandlingUnauthorized = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get devices => _devices;
  Map<String, dynamic>? get kpis => _kpis;
  List<Map<String, dynamic>> get distribucion => _distribucion;
  List<Map<String, dynamic>> get registrosPorMes => _registrosPorMes;
  Map<String, dynamic>? get estadoConexion => _estadoConexion;
  Map<String, dynamic>? get estadoDispositivos => _estadoDispositivos;
  List<Map<String, dynamic>> get estadoDesconexion => _estadoDesconexion;

  // Manejo centralizado de sesión expirada o no autorizada (401)
  Future<void> handleUnauthorized({String? message}) async {
    if (_isHandlingUnauthorized) return;
    _isHandlingUnauthorized = true;

    try {
      _devices = [];
      _kpis = null;
      _distribucion = [];
      _registrosPorMes = [];
      _estadoConexion = null;
      _estadoDispositivos = null;
      _estadoDesconexion = [];
      _errorMessage = null;
      await AuthController().handleUnauthorized(message: message);
    } finally {
      // Breve margen antes de permitir otro manejo para evitar duplicados concurrentes
      Future.delayed(const Duration(seconds: 1), () {
        _isHandlingUnauthorized = false;
      });
    }
  }

  /// Consulta el endpoint de GraphQL con el query de dashboardControl
  Future<void> fetchDashboardControl({
    String? desde = "",
    String? hasta = "",
    String? tipo = "",
  }) async {
    if (_isHandlingUnauthorized) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Construcción de argumentos dinámicos para GraphQL
    final args = <String>[];
    if (desde != null && desde.trim().isNotEmpty) args.add('desde: "$desde"');
    if (hasta != null && hasta.trim().isNotEmpty) args.add('hasta: "$hasta"');
    if (tipo != null && tipo.trim().isNotEmpty) args.add('tipo: "$tipo"');
    final argsString = args.isNotEmpty ? '(${args.join(', ')})' : '';

    final query = '''
query {
  dashboardControl$argsString {
    kpis {
      horasOperacion
      plcsActivos
      totalRegistros
    }
    registrosPorMes {
      mes
      total
    }
    distribucionPorTipo {
      tipo
      totalPlcs
      porcentaje
    }
    plcs {
      nombre
      ubicacion
      tipo
      totalRegistros
      fechaRegistro
    }
    estado_conexion{
      actual
      anterior
    }
    estado_dispositivos{
      buenEstado
      malEstado
      requiereAtencion
      total
    }
    estado_desconexion{
      tipo
      porcentaje
    }
  }
}
''';
    try {
      final token = AuthController().token;
      if (token == null || token.trim().isEmpty) {
        await handleUnauthorized();
        return;
      }

      final response = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/api/graphql'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'query': query}),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map && decoded.containsKey('data') && decoded['data'] != null) {
          final data = decoded['data'] as Map<String, dynamic>;
          final dash = data['dashboardControl'] as Map<String, dynamic>?;
          if (dash != null) {
            _kpis = dash['kpis'] as Map<String, dynamic>?;
            _estadoConexion = (dash['estado_conexion'] ?? dash['estadoConexion']) as Map<String, dynamic>?;
            _estadoDispositivos = (dash['estado_dispositivos'] ?? dash['estadoDispositivos']) as Map<String, dynamic>?;
            _estadoDesconexion = ((dash['estado_desconexion'] ?? dash['estadoDesconexion']) as List?)
                    ?.map((e) => Map<String, dynamic>.from(e as Map))
                    .toList() ??
                [];
            _distribucion = (dash['distribucionPorTipo'] as List?)
                    ?.map((e) => Map<String, dynamic>.from(e as Map))
                    .toList() ??
                [];
            _registrosPorMes = (dash['registrosPorMes'] as List?)
                    ?.map((e) => Map<String, dynamic>.from(e as Map))
                    .toList() ??
                [];
            final rawPlcs = dash['plcs'] as List?;
            if (rawPlcs != null) {
              _devices = rawPlcs.map((item) {
                final map = Map<String, dynamic>.from(item as Map);
                final totalReg = (map['totalRegistros'] as num?)?.toInt() ?? 0;
                final fechaReg = map['fechaRegistro']?.toString() ??
                    map['fecha_registro']?.toString() ??
                    map['ultimaSenal']?.toString() ??
                    map['ultima_senal']?.toString();

                return {
                  'name': map['nombre']?.toString() ?? 'PLC Sin Nombre',
                  'type': map['tipo']?.toString() ?? 'N/A',
                  'location': map['ubicacion']?.toString() ?? 'N/A',
                  'status': totalReg > 0 || fechaReg != null ? 'Activo' : 'Inactivo',
                  'statusColor': totalReg > 0 || fechaReg != null
                      ? const Color(0xFF059669)
                      : const Color(0xFFDC2626),
                  'lastPing': fechaReg ?? 'Sin señal',
                  'totalRegistros': totalReg,
                };
              }).toList();
            } else {
              _devices = [];
            }
          }
        } else if (decoded is Map && decoded.containsKey('errors')) {
          final errors = decoded['errors'] as List;
          final errorMsg = errors
              .map((e) => e['message']?.toString() ?? 'Error desconocido')
              .join(', ');

          final lower = errorMsg.toLowerCase();
          final isUnauthorized = lower.contains('token') ||
              lower.contains('unauthorized') ||
              lower.contains('expirad') ||
              lower.contains('expired') ||
              lower.contains('no autenticado') ||
              lower.contains('autenticación') ||
              lower.contains('signature') ||
              lower.contains('401');

          if (isUnauthorized) {
            await handleUnauthorized(
              message: 'Tu sesión ha expirado o no es válida. Inicia sesión nuevamente.',
            );
            return;
          }

          _errorMessage = errorMsg;
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await handleUnauthorized();
        return;
      } else {
        _errorMessage = 'Error ${response.statusCode}: ${response.reasonPhrase}';
      }
    } catch (e) {
      if (!_isHandlingUnauthorized) {
        _errorMessage = 'Error al consultar GraphQL: $e';
      }
    } finally {
      _isLoading = false;
      if (!_isHandlingUnauthorized) {
        notifyListeners();
      }
    }
  }
}
