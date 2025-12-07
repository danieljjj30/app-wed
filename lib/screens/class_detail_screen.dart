// lib/screens/class_detail_screen.dart (CORREGIDO)

import 'package:flutter/material.dart';
import '../models/clase.dart';
import '../models/estudiante.dart';
import '../db/db_manager.dart';
import 'student_detail_screen.dart'; 
import 'student_assignment_screen.dart'; // ✅ NUEVA IMPORTACIÓN

class ClassDetailScreen extends StatefulWidget {
  final Clase clase;

  const ClassDetailScreen({super.key, required this.clase});

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  late Future<List<Estudiante>> _studentsFuture;
  // Se quita _allStudentsFuture ya que no usaremos el modal interno

  @override
  void initState() {
    super.initState();
    _loadStudents();
    // _allStudentsFuture ya no se necesita aquí
  }
  
  void _loadStudents() {
    if (widget.clase.id != null) {
      setState(() {
        _studentsFuture = DBManager.instance.getStudentsByClass(widget.clase.id!);
      });
    }
  }
  
  // ✅ FUNCIÓN DE NAVEGACIÓN A LA PANTALLA DE ASIGNACIÓN
  void _navigateAndAssignStudents() async {
    if (widget.clase.id == null) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: La clase no tiene ID. Guarde la clase primero.')),
        );
      }
      return;
    }

    // Navegar y esperar a que el usuario regrese
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentAssignmentScreen(clase: widget.clase),
      ),
    );
    
    // Al regresar, recargamos la lista para ver los estudiantes recién asignados
    if (!mounted) return;
    _loadStudents();
  }
  
  void _markParticipation(Estudiante estudiante) async {
    final updatedStudent = estudiante.copyWith(
      participacionCount: estudiante.participacionCount + 1,
    );

    await DBManager.instance.updateEstudiante(updatedStudent);
    
    _loadStudents(); // Recargar la lista para actualizar el contador
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${estudiante.nombre} ha participado! Total: ${updatedStudent.participacionCount}')),
      );
    }
  }

  // ❌ _showEnrollmentModal y _enrollStudentsBySection han sido ELIMINADOS
  //    para usar la navegación a la nueva pantalla de asignación.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.clase.nombre),
      ),
      // ✅ BOTÓN FLOTANTE PARA ASIGNAR (más visible y estándar)
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateAndAssignStudents, // Llama al nuevo método
        icon: const Icon(Icons.person_add),
        label: const Text('Asignar Estudiantes'),
      ),
      body: FutureBuilder<List<Estudiante>>(
        future: _studentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final students = snapshot.data ?? [];
          
          final int totalParticipations = students.fold(0, (sum, student) => sum + student.participacionCount);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Código: ${widget.clase.codigo}', style: const TextStyle(fontSize: 16)),
                    Text('Periodo: ${widget.clase.fechaInicio} al ${widget.clase.fechaFin}', style: const TextStyle(fontSize: 16)),
                    Text('Total Participaciones: $totalParticipations', 
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Estudiantes Inscritos (${students.length})', 
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        // ❌ ELIMINADO EL TEXTBUTTON para usar el FloatingActionButton
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: students.isEmpty
                    ? const Center(child: Text('No hay estudiantes inscritos en esta clase.'))
                    : ListView.builder(
                        itemCount: students.length,
                        itemBuilder: (context, index) {
                          final student = students[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: ListTile(
                              title: Text(student.nombre),
                              subtitle: Text('Sección: ${student.seccion} | Participaciones: ${student.participacionCount}'),
                              onTap: () {
                                Navigator.push(
                                  context, 
                                  MaterialPageRoute(builder: (context) => StudentDetailScreen(estudiante: student)),
                                ).then((_) => _loadStudents());
                              },
                              trailing: IconButton(
                                icon: const Icon(Icons.star, color: Colors.amber),
                                onPressed: () => _markParticipation(student),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}