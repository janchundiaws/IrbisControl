class PLCModel {
  final String id;
  final String tipoId;
  final String nombre;
  final String ubicacion;
  final String? observacion;
  final DateTime? fechaCreacion;

  PLCModel({
    required this.id,
    required this.tipoId,
    required this.nombre,
    required this.ubicacion,
    this.observacion,
    this.fechaCreacion,
  });

  factory PLCModel.fromJson(Map<String, dynamic> json) {
    final fechaStr = json['fecha_creacion'];
    return PLCModel(
      id: json['id'] ?? '',
      tipoId: json['tipo_id'] ?? json['id_tipo'] ?? '',
      nombre: json['nombre'] ?? '',
      ubicacion: json['ubicacion'] ?? '',
      observacion: json['observacion'],
      fechaCreacion: fechaStr != null ? DateTime.tryParse(fechaStr) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tipo_id': tipoId,
      'nombre': nombre,
      'ubicacion': ubicacion,
      if (observacion != null) 'observacion': observacion,
      if (fechaCreacion != null) 'fecha_creacion': fechaCreacion!.toIso8601String(),
    };
  }

  String get formattedDate {
    if (fechaCreacion == null) return 'N/A';
    final d = fechaCreacion!.toLocal();
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year;
    final hour = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$min';
  }
}
