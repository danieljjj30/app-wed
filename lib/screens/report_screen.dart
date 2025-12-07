// lib/screens/report_screen.dart

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/clase.dart';
import '../models/estudiante.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late Future<List<Clase>> _clasesFuture;
  late Future<List<Estudiante>> _estudiantesFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _clasesFuture = DBManager.instance.getClases();
      _estudiantesFuture = DBManager.instance.getEstudiantes();
    });
  }

  // Función auxiliar para calcular participaciones por clase
  int _calculateParticipations(Clase clase, List<Estudiante> estudiantes) {
    if (clase.id == null) return 0;
    
    return estudiantes
        .where((student) => student.claseIds.contains(clase.id!))
        .fold(0, (sum, student) => sum + student.participacionCount);
  }

  // Función para verificar si la clase ha terminado (fechaFin antes de hoy)
  bool _isClassFinished(Clase clase) {
    // Si la clase no tiene fecha de fin, no puede estar terminada
    if (clase.fechaFin.isEmpty) return false;
    
    final today = DateTime.now();
    try {
      final classEndDate = DateTime.parse(clase.fechaFin);
      // Usamos isBefore para determinar si la fecha de fin ya pasó
      return classEndDate.isBefore(today); 
    } catch (e) {
      debugPrint('Error al parsear fecha para clase ${clase.nombre}: $e');
      return false; 
    }
  }

  // Función para finalizar una clase (actualiza fechaFin a hoy)
  void _finalizeClass(Clase clase) async {
    if (clase.id == null) return;
    
    // Si ya está marcada como finalizada (basado en la fecha), no hacemos nada
    if (_isClassFinished(clase)) return;

    final today = DateTime.now();
    // Crea la fecha en el formato YYYY-MM-DD para la DB
    final newFechaFin = today.toIso8601String().substring(0, 10);
    
    final updatedClase = clase.copyWith(fechaFin: newFechaFin);

    // Llama al método de actualización de la clase en el DBManager
    await DBManager.instance.updateClase(updatedClase);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Clase "${clase.nombre}" finalizada y archivada.')),
      );
    }
    _loadData(); // Recargar los datos para actualizar las secciones activa/finalizada
  }

  // Función: Mostrar detalles del reporte de la clase (estudiantes y acción de finalizar)
  void _showClassReportDetails(Clase clase, List<Estudiante> allStudents) {
    if (clase.id == null) return;
    
    // Obtener solo los estudiantes asignados a esta clase
    final assignedStudents = allStudents
        .where((s) => s.claseIds.contains(clase.id!))
        .toList();
    
    // Ordenar por nombre
    assignedStudents.sort((a, b) => a.nombre.compareTo(b.nombre));

    final bool finished = _isClassFinished(clase);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.8,
          minChildSize: 0.5,
          maxChildSize: 1.0,
          expand: false,
          builder: (_, controller) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Reporte de: ${clase.nombre}', 
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
                  ),
                ),
                
                // --- BOTÓN / ESTATUS ---
                // Muestra el botón 'Finalizar Clase' si está activa, o el estatus si está finalizada
                finished
                  ? const Padding(
                      padding: EdgeInsets.only(bottom: 16.0),
                      child: Text('ESTA CLASE YA ESTÁ ARCHIVADA.', 
                        style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    )
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context); // Cierra el modal antes de finalizar
                          _finalizeClass(clase);
                        },
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('FINALIZAR CLASE Y ARCHIVAR'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                const Divider(),
                
                // --- Lista de Estudiantes ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Text(
                    'Estudiantes (${assignedStudents.length}) y Participaciones:', 
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)
                  ),
                ),
                Expanded(
                  child: assignedStudents.isEmpty
                      ? const Center(child: Text('Esta clase no tiene estudiantes asignados.'))
                      : ListView.builder(
                          controller: controller,
                          itemCount: assignedStudents.length,
                          itemBuilder: (context, index) {
                            final student = assignedStudents[index];
                            return ListTile(
                              leading: CircleAvatar(child: Text(student.nombre[0])),
                              title: Text(student.nombre),
                              subtitle: Text('Sección: ${student.seccion}'),
                              trailing: Chip(
                                label: Text(student.participacionCount.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                                padding: const EdgeInsets.all(4),
                                backgroundColor: Colors.amber.shade100,
                                labelStyle: TextStyle(color: Colors.amber.shade900),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([_clasesFuture, _estudiantesFuture]),
      builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error al cargar datos: ${snapshot.error}'));
        }

        final List<Clase> allClases = snapshot.data![0];
        final List<Estudiante> estudiantes = snapshot.data![1];

        // FILTRADO: Dividir clases
        final List<Clase> finishedClases = allClases.where(_isClassFinished).toList();
        final List<Clase> activeClases = allClases.where((clase) => !_isClassFinished(clase)).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // === SECCIÓN DE CLASES ACTIVAS ===
              _buildReportSection(
                title: 'Clases Activas (${activeClases.length})',
                icon: Icons.school,
                clases: activeClases,
                estudiantes: estudiantes,
                isFinishedSection: false,
              ),

              const SizedBox(height: 30),

              // === SECCIÓN DE CLASES FINALIZADAS ===
              _buildReportSection(
                title: 'Clases Finalizadas (${finishedClases.length})',
                icon: Icons.archive,
                clases: finishedClases,
                estudiantes: estudiantes,
                isFinishedSection: true,
              ),
            ],
          ),
        );
      },
    );
  }

  // Widget auxiliar para construir una sección de reportes (activas o finalizadas)
  Widget _buildReportSection({
    required String title,
    required IconData icon,
    required List<Clase> clases,
    required List<Estudiante> estudiantes,
    required bool isFinishedSection,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Theme.of(context).primaryColor),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const Divider(),
        clases.isEmpty
            ? Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  isFinishedSection 
                    ? 'No hay clases que hayan finalizado aún.' 
                    : 'Todas las clases terminadas. ¡Crea una nueva!',
                  style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: clases.length,
                itemBuilder: (context, index) {
                  final clase = clases[index];
                  final int participations = _calculateParticipations(clase, estudiantes);
                  
                  final DateTime classEndDate = DateTime.parse(clase.fechaFin);

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(clase.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        isFinishedSection 
                          ? 'Finalizada: ${classEndDate.day}/${classEndDate.month}/${classEndDate.year}'
                          : 'Finaliza: ${classEndDate.day}/${classEndDate.month}/${classEndDate.year}',
                      ),
                      // Acción: Muestra los detalles de los estudiantes y la opción de finalizar/archivar
                      onTap: () => _showClassReportDetails(clase, estudiantes), 
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Participaciones', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text(
                            participations.toString(),
                            style: TextStyle(
                              fontSize: 18, 
                              fontWeight: FontWeight.bold, 
                              color: isFinishedSection ? Colors.green.shade700 : Theme.of(context).colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ],
    );
  }
}