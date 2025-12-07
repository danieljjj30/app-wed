// lib/screens/student_assignment_screen.dart

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/clase.dart';
import '../models/estudiante.dart';

class StudentAssignmentScreen extends StatefulWidget {
  final Clase clase;

  const StudentAssignmentScreen({super.key, required this.clase});

  @override
  State<StudentAssignmentScreen> createState() => _StudentAssignmentScreenState();
}

class _StudentAssignmentScreenState extends State<StudentAssignmentScreen> {
  // Lista de todos los estudiantes
  late Future<List<Estudiante>> _allStudentsFuture;
  
  // Lista de secciones únicas para el filtro
  late Future<List<String>> _sectionsFuture;
  
  // IDs de los estudiantes seleccionados actualmente
  final Set<int> _selectedStudentIds = {}; 
  
  // Sección seleccionada para el filtro
  String? _selectedSection;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    // Aseguramos que se carguen todos los estudiantes y todas las secciones únicas
    _allStudentsFuture = DBManager.instance.getEstudiantes();
    _sectionsFuture = DBManager.instance.getUniqueSections(); 
  }

  // Inicializa la lista de IDs seleccionados la primera vez que se renderiza
  void _initializeSelectedStudents(List<Estudiante> allStudents) {
    // CORRECCIÓN de nulabilidad de widget.clase.id (aplicada previamente)
    if (widget.clase.id == null) return; 
    
    if (_selectedStudentIds.isEmpty && allStudents.isNotEmpty) {
      for (var student in allStudents) {
        // Usamos '!' para garantizar que widget.clase.id es int
        if (student.id != null && student.claseIds.contains(widget.clase.id!)) { 
          _selectedStudentIds.add(student.id!);
        }
      }
    }
  }

  // Maneja la lógica de selección/deselección
  void _toggleStudentSelection(Estudiante student) {
    // ✅ CORRECCIÓN FINAL: Usamos una variable local no nula para asegurar el tipo int
    final int? studentId = student.id; 
    if (studentId == null) return;

    setState(() {
      if (_selectedStudentIds.contains(studentId)) {
        _selectedStudentIds.remove(studentId);
      } else {
        _selectedStudentIds.add(studentId);
      }
    });
  }

  // Guarda los cambios en la base de datos
  void _saveAssignments(List<Estudiante> allStudents) async {
    // Si la clase no tiene ID, no podemos asignar estudiantes
    if (widget.clase.id == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: La clase no tiene un ID válido para asignación.')),
        );
      }
      return;
    }
    
    int changesMade = 0;
    
    // Iteramos sobre TODOS los estudiantes
    for (var student in allStudents) {
      // Usamos una variable local no nula para evitar problemas de promoción en Dart
      final int? studentId = student.id;
      if (studentId == null) continue;

      bool isCurrentlySelected = _selectedStudentIds.contains(studentId);
      // Usamos '!' para garantizar que widget.clase.id es int
      bool wasPreviouslyAssigned = student.claseIds.contains(widget.clase.id!); 

      // Si el estado no ha cambiado, pasamos al siguiente
      if (isCurrentlySelected == wasPreviouslyAssigned) {
        continue;
      }

      Set<int> updatedClaseIds = student.claseIds.toSet();

      if (isCurrentlySelected) {
        // Asignar: añadir el ID de la clase (int)
        updatedClaseIds.add(widget.clase.id!); 
      } else {
        // Desasignar: remover el ID de la clase (int)
        updatedClaseIds.remove(widget.clase.id!);
      }

      final updatedStudent = student.copyWith(
        claseIds: updatedClaseIds.toList(), 
      );

      await DBManager.instance.updateEstudiante(updatedStudent);
      changesMade++;
    }
    
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Se guardaron $changesMade cambios de asignación.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Asignar a Clase: ${widget.clase.nombre}'),
      ),
      body: FutureBuilder<List<dynamic>>(
        // Esperamos que se carguen estudiantes Y secciones antes de renderizar
        future: Future.wait([_allStudentsFuture, _sectionsFuture]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error al cargar datos: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('No hay datos de estudiantes.'));
          }

          final List<Estudiante> allStudents = snapshot.data![0];
          final List<String> uniqueSections = snapshot.data![1];
          
          _initializeSelectedStudents(allStudents);

          // Aplicar filtro de sección
          final List<Estudiante> filteredStudents = allStudents
              .where((s) => _selectedSection == null || s.seccion == _selectedSection)
              .toList();

          return Column(
            children: [
              // --- Dropdown de Filtro por Sección ---
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por Sección',
                    border: OutlineInputBorder(),
                  ),
                  value: _selectedSection,
                  hint: const Text('Mostrar todas las secciones'),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('Todas las Secciones'),
                    ),
                    ...uniqueSections.map((section) => DropdownMenuItem<String>(
                          value: section,
                          child: Text(section),
                        )),
                  ],
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedSection = newValue;
                    });
                  },
                ),
              ),
              
              const Divider(height: 1),

              // --- Lista de Estudiantes Filtrada (con Checkboxes) ---
              Expanded(
                child: filteredStudents.isEmpty
                    ? const Center(child: Text('No hay estudiantes para la sección seleccionada.'))
                    : ListView.builder(
                        itemCount: filteredStudents.length,
                        itemBuilder: (context, index) {
                          final student = filteredStudents[index];
                          // Usamos el ID del estudiante (int?) para la verificación
                          final isAssigned = student.id != null && _selectedStudentIds.contains(student.id);

                          return ListTile(
                            title: Text(student.nombre),
                            subtitle: Text('Sección: ${student.seccion}'),
                            trailing: Checkbox(
                              value: isAssigned,
                              // El onChanged llama al método que ya maneja la nulabilidad del student.id
                              onChanged: student.id != null ? (_) => _toggleStudentSelection(student) : null,
                            ),
                            onTap: () => _toggleStudentSelection(student),
                          );
                        },
                      ),
              ),

              // --- Botón de Guardar ---
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton.icon(
                  onPressed: () => _saveAssignments(allStudents),
                  icon: const Icon(Icons.save),
                  label: const Text('Guardar Asignaciones'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}