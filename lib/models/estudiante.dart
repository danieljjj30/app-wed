// lib/models/estudiante.dart

class Estudiante {
  final int? id;
  final String nombre;
  final String seccion;
  final int participacionCount;
  final List<int> claseIds; // ✅ Debe ser List<int>

  const Estudiante({
    this.id,
    required this.nombre,
    required this.seccion,
    this.participacionCount = 0,
    this.claseIds = const [],
  });

  // Método para leer datos de la base de datos (Deserialización)
  factory Estudiante.fromMap(Map<String, dynamic> map) {
    // 1. Lee la cadena de la DB
    final String idsString = map['claseIds'] as String;
    
    // 2. Convierte la cadena (ej. "1,2,3") a List<int> ([1, 2, 3])
    final List<int> parsedClaseIds = idsString.split(',')
        .where((s) => s.isNotEmpty) // Filtra cadenas vacías si la lista es vacía
        .map((s) => int.tryParse(s) ?? 0)
        .where((id) => id > 0) // Filtra cualquier error de parseo
        .toList();

    return Estudiante(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      seccion: map['seccion'] as String,
      participacionCount: map['participacionCount'] as int,
      claseIds: parsedClaseIds, // ✅ Lista de enteros corregida
    );
  }

  // Método para escribir datos en la base de datos (Serialización)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'seccion': seccion,
      'participacionCount': participacionCount,
      // 3. Convierte List<int> ([1, 2, 3]) a String (ej. "1,2,3")
      'claseIds': claseIds.join(','), 
    };
  }
  
  // Método copyWith (asumo que ya lo tienes)
  Estudiante copyWith({
    int? id,
    String? nombre,
    String? seccion,
    int? participacionCount,
    List<int>? claseIds,
  }) {
    return Estudiante(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      seccion: seccion ?? this.seccion,
      participacionCount: participacionCount ?? this.participacionCount,
      claseIds: claseIds ?? this.claseIds,
    );
  }
}