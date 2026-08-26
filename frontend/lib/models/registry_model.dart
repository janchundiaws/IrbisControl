class RegistryModel {
  final String id;
  final String usuarioId;
  final DateTime? fechaRegistro;
  final Map<String, dynamic> extraFields;

  RegistryModel({
    required this.id,
    required this.usuarioId,
    this.fechaRegistro,
    required this.extraFields,
  });

  factory RegistryModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] ?? '';
    final usuarioId = json['usuario_id'] ?? '';
    final fechaStr = json['fecha_registro'];
    final DateTime? fecha = fechaStr != null ? DateTime.tryParse(fechaStr) : null;
    
    // Filtramos los campos fijos para quedarnos únicamente con los dinámicos
    final extra = Map<String, dynamic>.from(json);
    extra.remove('id');
    extra.remove('usuario_id');
    extra.remove('fecha_registro');
    
    return RegistryModel(
      id: id,
      usuarioId: usuarioId,
      fechaRegistro: fecha,
      extraFields: extra,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      if (fechaRegistro != null) 'fecha_registro': fechaRegistro!.toIso8601String(),
      ...extraFields,
    };
  }

  // Helper para obtener un campo dinámico de forma segura
  dynamic get(String key, {dynamic defaultValue}) {
    return extraFields[key] ?? defaultValue;
  }
}
