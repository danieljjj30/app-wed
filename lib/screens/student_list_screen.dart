// lib/screens/student_list_screen.dart

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/estudiante.dart';
import 'student_form_screen.dart'; // Necesario para la edición

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  late Future<List<Estudiante>> _estudiantesFuture;

  @override
  void initState() {
    super.initState();
    _loadEstudiantes();
  }

  void _loadEstudiantes() {
    setState(() {
      _estudiantesFuture = DBManager.instance.getEstudiantes();
    });
  }

  void _navigateAndReload(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
    _loadEstudiantes(); // Recargar la lista al regresar
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Estudiante>>(
      future: _estudiantesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error al cargar estudiantes: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
              child: Text('No hay estudiantes registrados.')
          );
        }

        final estudiantes = snapshot.data!;
        
        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: estudiantes.length,
          itemBuilder: (context, index) {
            final estudiante = estudiantes[index];
            
            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(child: Text(estudiante.nombre[0])),
                title: Text(estudiante.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Sección: ${estudiante.seccion} | Participaciones: ${estudiante.participacionCount}'),
                
                // BOTÓN DE ACCIÓN: Editar
                trailing: IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () {
                    // Navega al formulario de estudiante para edición, pasando el objeto 'estudiante'
                    _navigateAndReload(StudentFormScreen(estudiante: estudiante));
                  },
                ),
                onTap: () {
                  // Acción al hacer tap (ej. ver detalles del estudiante)
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Detalles de ${estudiante.nombre} (Pendiente)')),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}