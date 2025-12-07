// lib/models/inscripcion.dart
// Este modelo maneja la relación muchos a muchos entre Clase y Estudiante
class Inscripcion {
  final int? id;
  final int claseId;
  final int estudianteId;

  Inscripcion({
    this.id,
    required this.claseId,
    required this.estudianteId,
  });

  // Convierte a Map (para guardar en SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'claseId': claseId,
      'estudianteId': estudianteId,
    };
  }

  // Crea el objeto a partir del Map (al leer de SQLite)
  factory Inscripcion.fromMap(Map<String, dynamic> map) {
    return Inscripcion(
      id: map['id'] as int?,
      claseId: map['claseId'] as int,
      estudianteId: map['estudianteId'] as int,
    );
  }
}