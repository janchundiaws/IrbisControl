import 'package:flutter/material.dart';

class TipoModel {
  final String id;
  final String usuarioId;
  final String tipo; // barco, industria, camaronera
  final String nombre;
  final String? observacion;
  final DateTime? fechaCreacion;

  TipoModel({
    required this.id,
    required this.usuarioId,
    required this.tipo,
    required this.nombre,
    this.observacion,
    this.fechaCreacion,
  });

  factory TipoModel.fromJson(Map<String, dynamic> json) {
    final fechaStr = json['fecha_creacion'];
    return TipoModel(
      id: json['id'] ?? '',
      usuarioId: json['usuario_id'] ?? json['id_usuario'] ?? '',
      tipo: json['tipo'] ?? 'barco',
      nombre: json['nombre'] ?? '',
      observacion: json['observacion'],
      fechaCreacion: fechaStr != null ? DateTime.tryParse(fechaStr) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'tipo': tipo,
      'nombre': nombre,
      if (observacion != null) 'observacion': observacion,
      if (fechaCreacion != null) 'fecha_creacion': fechaCreacion!.toIso8601String(),
    };
  }

  String get displayTipo {
    switch (tipo.toLowerCase()) {
      case 'barco':
        return 'Barco';
      case 'industria':
        return 'Industria';
      case 'camaronera':
        return 'Camaronera';
      default:
        return tipo.isNotEmpty ? '${tipo[0].toUpperCase()}${tipo.substring(1)}' : tipo;
    }
  }

  IconData get icon {
    switch (tipo.toLowerCase()) {
      case 'barco':
        return Icons.directions_boat_outlined;
      case 'industria':
        return Icons.factory_outlined;
      case 'camaronera':
        return Icons.water_outlined;
      default:
        return Icons.category_outlined;
    }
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
