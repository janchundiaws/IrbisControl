class UserModel {
  final String id;
  final String nombre;
  final String apellido;
  final String cedula;
  final String tipo; // barco, auto, empresa, etc.
  final bool activo;

  UserModel({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.cedula,
    required this.tipo,
    required this.activo,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      nombre: json['nombre'] ?? '',
      apellido: json['apellido'] ?? '',
      cedula: json['cedula'] ?? '',
      tipo: json['tipo'] ?? 'user',
      activo: json['activo'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'apellido': apellido,
      'cedula': cedula,
      'tipo': tipo,
      'activo': activo,
    };
  }

  String get fullName => '$nombre $apellido';
}
