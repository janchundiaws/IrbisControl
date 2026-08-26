class ApiResponse {
  final bool success;
  final int codigo;
  final String mensaje;
  final dynamic data;

  ApiResponse({
    required this.success,
    required this.codigo,
    required this.mensaje,
    this.data,
  });

  factory ApiResponse.fromJson(Map<String, dynamic> json) {
    return ApiResponse(
      success: json['success'] ?? false,
      codigo: json['codigo'] ?? 0,
      mensaje: json['mensaje'] ?? '',
      data: json['data'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'codigo': codigo,
      'mensaje': mensaje,
      'data': data,
    };
  }
}
