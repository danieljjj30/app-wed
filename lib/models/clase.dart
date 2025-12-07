// lib/models/clase.dart

class Clase {
  final int? id;
  final String nombre;
  final String codigo;
  final String fechaInicio;
  final String fechaFin;

  Clase({
    this.id,
    required this.nombre,
    required this.codigo,
    required this.fechaInicio,
    required this.fechaFin,
  });

  // Constructor para crear Clase desde un Map (usado en DBManager)
  factory Clase.fromMap(Map<String, dynamic> map) {
    return Clase(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      codigo: map['codigo'] as String,
      fechaInicio: map['fechaInicio'] as String,
      fechaFin: map['fechaFin'] as String,
    );
  }

  // Método para convertir Clase a un Map (usado en DBManager)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'codigo': codigo,
      'fechaInicio': fechaInicio,
      'fechaFin': fechaFin,
    };
  }

  // ✅ MÉTODO FALTANTE: copyWith
  // Este método permite crear una copia de la clase con campos modificados, 
  // lo que resuelve el error en report_screen.dart.
  Clase copyWith({
    int? id,
    String? nombre,
    String? codigo,
    String? fechaInicio,
    String? fechaFin,
  }) {
    return Clase(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      codigo: codigo ?? this.codigo,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
    );
  }
}