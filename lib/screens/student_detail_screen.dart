// lib/screens/student_detail_screen.dart

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/estudiante.dart';
import '../models/clase.dart'; // <--- CORRECCIÓN 1: IMPORTAR CLASE
import 'student_form_screen.dart'; // Para la edición

class StudentDetailScreen extends StatefulWidget {
  final Estudiante estudiante;

  const StudentDetailScreen({super.key, required this.estudiante});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  late Estudiante _currentEstudiante;
  late Future<List<Clase>> _clasesFuture; // Ahora 'Clase' es reconocido

  @override
  void initState() {
    super.initState();
    _currentEstudiante = widget.estudiante;
    _loadClasses();
  }

  void _loadClasses() {
    // Cargar todas las clases, el filtro por IDs se aplica en el builder
    setState(() {
      _clasesFuture = DBManager.instance.getClases(); 
    });
  }

  // Navega a la pantalla de edición y actualiza los datos al regresar
  void _editStudent() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentFormScreen(estudiante: _currentEstudiante),
      ),
    );

    // Recargar el estudiante de la DB para ver los cambios de edición
    if (!mounted) return;
    final allStudents = await DBManager.instance.getEstudiantes();
    final latestStudent = allStudents.firstWhere(
      (s) => s.id == _currentEstudiante.id,
      orElse: () => _currentEstudiante,
    );

    setState(() {
      _currentEstudiante = latestStudent;
    });
    _loadClasses();
  }

  // Restablecer el contador de participaciones a cero


  // Muestra diálogo de confirmación para eliminar
  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: Text('¿Está seguro de que desea eliminar a ${_currentEstudiante.nombre}?'),
        actions: <Widget>[
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () {
              Navigator.of(ctx).pop();
            },
          ),
          TextButton(
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
            onPressed: () async {
              if (_currentEstudiante.id == null) {
                if (mounted) Navigator.of(ctx).pop(); 
                return;
              }
              
              // CORRECCIÓN 2: Llama a un método que debe existir en DBManager
              await DBManager.instance.deleteEstudiante(_currentEstudiante.id!); 
              
              if (!mounted) return; // CORRECCIÓN 4: Chequeo de mounted
              Navigator.of(ctx).pop(); // Cierra el diálogo
              Navigator.of(context).pop(); // Cierra la pantalla de detalles
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentEstudiante.nombre),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _editStudent,
            tooltip: 'Editar Estudiante',
          ),
          IconButton(
            icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
            onPressed: _confirmDelete,
            tooltip: 'Eliminar Estudiante',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // --- Tarjeta de Participación y Sección ---
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sección: ${_currentEstudiante.seccion}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Participaciones: ${_currentEstudiante.participacionCount}', 
                             style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // --- Lista de Clases Inscritas ---
            const Text(
              'Clases Inscritas',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Divider(),

            FutureBuilder<List<Clase>>( // Ahora 'Clase' es reconocido
              future: _clasesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error al cargar clases: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text('No hay clases disponibles.'),
                    ),
                  );
                }

                // Filtrar solo las clases donde el estudiante está inscrito
                final allClases = snapshot.data!;
                final enrolledClases = allClases.where(
                  // CORRECCIÓN 3: Agregar chequeo de nulidad para el ID de Clase
                  (clase) => clase.id != null && _currentEstudiante.claseIds.contains(clase.id!), 
                ).toList();

                if (enrolledClases.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text('Este estudiante no está inscrito en ninguna clase.'),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: enrolledClases.length,
                  itemBuilder: (context, index) {
                    final clase = enrolledClases[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: const Icon(Icons.school),
                        title: Text(clase.nombre),
                        subtitle: Text('Código: ${clase.codigo}'),
                        // onTap aquí podría llevar a ClassDetailScreen
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}