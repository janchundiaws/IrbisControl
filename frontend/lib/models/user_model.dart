class UserModel {
  final String id;
  final String nombre;
  final String apellido;
  final String cedula;
  final String tipo; // barco, auto, empresa, etc.
  final bool activo;
  final String rol; // basico, administrador
  final String? correo;
  final String? direccion;
  final String passwordHash;

  UserModel({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.cedula,
    required this.tipo,
    required this.activo,
    required this.rol,
    this.correo,
    this.direccion,
    required this.passwordHash,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      nombre: json['nombre'] ?? '',
      apellido: json['apellido'] ?? '',
      cedula: json['cedula'] ?? '',
      tipo: json['tipo'] ?? 'user',
      activo: json['activo'] ?? true,
      rol: json['rol'] ?? 'basico',
      correo: json['correo'],
      direccion: json['direccion'],
      passwordHash: json['password_hash'] ?? '',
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
      'rol': rol,
      if (correo != null) 'correo': correo,
      if (direccion != null) 'direccion': direccion,
      'password_hash': passwordHash,
    };
  }

  String get fullName => '$nombre $apellido';
}
