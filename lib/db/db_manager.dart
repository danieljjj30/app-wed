// lib/db/db_manager.dart

import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/clase.dart';
import '../models/estudiante.dart';

class DBManager {
  // Patrón Singleton
  static final DBManager instance = DBManager._privateConstructor();
  static Database? _database;

  DBManager._privateConstructor();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'gestion_docente.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  // Definición de Esquema (Creación de Tablas)
  Future _onCreate(Database db, int version) async {
    // Tabla Clases
    await db.execute('''
      CREATE TABLE clases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        codigo TEXT NOT NULL,
        fechaInicio TEXT NOT NULL,
        fechaFin TEXT NOT NULL
      )
    ''');

    // Tabla Estudiantes
    await db.execute('''
      CREATE TABLE estudiantes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        seccion TEXT NOT NULL,
        participacionCount INTEGER NOT NULL,
        claseIds TEXT NOT NULL
      )
    ''');
  }

// ------------------------------------------------------------------
// 📚 Métodos para Clases (`Clase`)
// ------------------------------------------------------------------

  // Crear Clase (solo insert)
  Future<int> createClase(Clase clase) async {
    final db = await database;
    return await db.insert('clases', clase.toMap());
  }

  // Actualizar Clase
  Future<int> updateClase(Clase clase) async {
    final db = await database;
    if (clase.id == null) {
      throw ArgumentError('La clase debe tener un ID para ser actualizada.');
    }
    return await db.update(
      'clases',
      clase.toMap(),
      where: 'id = ?',
      whereArgs: [clase.id],
    );
  }
  
  // Obtener todas las Clases
  Future<List<Clase>> getClases() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('clases', orderBy: 'id DESC'); 
    
    return List.generate(maps.length, (i) {
      return Clase.fromMap(maps[i]);
    });
  }
  
  // Eliminar Clase (y desvincular estudiantes)
  Future<int> deleteClase(int id) async {
    final db = await database;
    
    // 1. Desvincular la clase de los estudiantes
    final studentsMaps = await db.query('estudiantes');
    
    for (var studentMap in studentsMaps) {
      final estudiante = Estudiante.fromMap(studentMap);
      
      if (estudiante.claseIds.contains(id)) {
        estudiante.claseIds.remove(id);
        
        await db.update(
          'estudiantes',
          {
            ...estudiante.toMap(), 
            // Esto asegura que la cadena se actualice en la DB después de remover el ID.
            'claseIds': estudiante.claseIds.join(','), 
          },
          where: 'id = ?',
          whereArgs: [estudiante.id],
        );
      }
    }

    // 2. Eliminar la clase
    return await db.delete(
      'clases',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

// ------------------------------------------------------------------
// 🧑‍🎓 Métodos para Estudiantes (`Estudiante`)
// ------------------------------------------------------------------

  // Insertar Estudiante
  Future<int> createEstudiante(Estudiante estudiante) async {
    final db = await database;
    return await db.insert('estudiantes', estudiante.toMap());
  }
  
  // Actualizar Estudiante (usado para edición y marcar participación)
  Future<int> updateEstudiante(Estudiante estudiante) async {
    final db = await database;
    return await db.update(
      'estudiantes',
      estudiante.toMap(),
      where: 'id = ?',
      whereArgs: [estudiante.id],
    );
  }

  // Obtener todos los Estudiantes
  Future<List<Estudiante>> getEstudiantes() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('estudiantes', orderBy: 'nombre ASC'); 
    
    return List.generate(maps.length, (i) {
      return Estudiante.fromMap(maps[i]);
    });
  }
  
  // Obtener Secciones Únicas (para el Dropdown)
  Future<List<String>> getUniqueSections() async {
    final db = await database;
    
    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT DISTINCT seccion FROM estudiantes WHERE seccion IS NOT NULL AND seccion != "" ORDER BY seccion'
    );
    
    return result.map((map) => map['seccion'] as String).toList();
  }

  // Obtener estudiantes inscritos en una clase específica
  Future<List<Estudiante>> getStudentsByClass(int claseId) async {
    final db = await database;
    
    final List<Map<String, dynamic>> maps = await db.rawQuery(
      '''
      SELECT * FROM estudiantes
      WHERE claseIds LIKE ?
      OR claseIds LIKE ?
      OR claseIds LIKE ?
      OR claseIds = ?
      ''',
      [
        '%,$claseId,%', 
        '$claseId,%', 
        '%,$claseId', 
        '$claseId'
      ]
    );
    
    final List<Estudiante> allStudents = List.generate(maps.length, (i) {
      return Estudiante.fromMap(maps[i]);
    });
    
    // Filtro final para asegurar que la lista de IDs de Estudiante.claseIds contiene el ID
    return allStudents
        .where((estudiante) => estudiante.claseIds.contains(claseId))
        .toList();
  }

  // EL MÉTODO FALTANTE: Eliminar Estudiante
  Future<int> deleteEstudiante(int id) async {
    final db = await database;
    return await db.delete(
      'estudiantes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}