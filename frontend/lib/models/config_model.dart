class ConfigModel {
  final String id;
  final String usuarioId;
  final Map<String, dynamic> reporte1;
  final Map<String, dynamic> reporte2;
  final Map<String, dynamic> reporte3;

  ConfigModel({
    required this.id,
    required this.usuarioId,
    required this.reporte1,
    required this.reporte2,
    required this.reporte3,
  });

  factory ConfigModel.fromJson(Map<String, dynamic> json) {
    return ConfigModel(
      id: json['id'] ?? '',
      usuarioId: json['usuario_id'] ?? '',
      reporte1: Map<String, dynamic>.from(json['reporte_1'] ?? {}),
      reporte2: Map<String, dynamic>.from(json['reporte_2'] ?? {}),
      reporte3: Map<String, dynamic>.from(json['reporte_3'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'reporte_1': reporte1,
      'reporte_2': reporte2,
      'reporte_3': reporte3,
    };
  }
}
