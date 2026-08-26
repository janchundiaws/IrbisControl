class RegistryModel {
  final String id;
  final String usuarioId;
  final Map<String, dynamic> extraFields;

  RegistryModel({
    required this.id,
    required this.usuarioId,
    required this.extraFields,
  });

  factory RegistryModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] ?? '';
    final usuarioId = json['usuario_id'] ?? '';
    
    // Filtramos los campos fijos para quedarnos únicamente con los dinámicos
    final extra = Map<String, dynamic>.from(json);
    extra.remove('id');
    extra.remove('usuario_id');
    
    return RegistryModel(
      id: id,
      usuarioId: usuarioId,
      extraFields: extra,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      ...extraFields,
    };
  }

  // Helper para obtener un campo dinámico de forma segura
  dynamic get(String key, {dynamic defaultValue}) {
    return extraFields[key] ?? defaultValue;
  }
}
