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

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get devices => _devices;
  Map<String, dynamic>? get kpis => _kpis;
  List<Map<String, dynamic>> get distribucion => _distribucion;
  List<Map<String, dynamic>> get registrosPorMes => _registrosPorMes;

  /// Consulta el endpoint de GraphQL con el query de dashboardControl
  Future<void> fetchDashboardControl({
    String? desde = "",
    String? hasta = "",
    String? tipo = "",
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final token = AuthController().token;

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
  }
}
''';

    try {
      final response = await _client.post(
        Uri.parse('${AppConstants.baseUrl}/api/graphql'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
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
          _errorMessage = (decoded['errors'] as List)
              .map((e) => e['message']?.toString() ?? 'Error desconocido')
              .join(', ');
        }
      } else {
        _errorMessage = 'Error ${response.statusCode}: ${response.reasonPhrase}';
      }
    } catch (e) {
      _errorMessage = 'Error al consultar GraphQL: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
