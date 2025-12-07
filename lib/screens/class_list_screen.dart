// lib/screens/class_list_screen.dart (CORREGIDO)

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/clase.dart';
import 'class_form_screen.dart'; 
import 'class_detail_screen.dart'; // ¡IMPORTACIÓN NECESARIA!

class ClassListScreen extends StatefulWidget {
  const ClassListScreen({super.key});

  @override
  State<ClassListScreen> createState() => _ClassListScreenState();
}

class _ClassListScreenState extends State<ClassListScreen> {
  late Future<List<Clase>> _clasesFuture;

  @override
  void initState() {
    super.initState();
    _loadClases();
  }

  void _loadClases() {
    setState(() {
      _clasesFuture = DBManager.instance.getClases();
    });
  }

  void _navigateAndReload(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
    if (!mounted) return;
    _loadClases(); // Recargar la lista al regresar
  }

  // Función para confirmar y eliminar clase
  void _deleteClase(Clase clase) {
    if (clase.id == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: Text('¿Estás seguro de que quieres eliminar la clase "${clase.nombre}"? Esto también desvinculará a todos los estudiantes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Cerrar diálogo
              
              await DBManager.instance.deleteClase(clase.id!); 
              
              if (!mounted) return; 
              
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Clase eliminada con éxito.')),
              );
              _loadClases(); // Recargar la lista
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Clase>>(
      future: _clasesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error al cargar clases: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
              child: Text('No hay clases registradas. Usa el botón "+" para agregar una.')
          );
        }

        final clases = snapshot.data!;
        
        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: clases.length,
          itemBuilder: (context, index) {
            final clase = clases[index];
            
            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(clase.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Código: ${clase.codigo}'),
                // BOTONES DE ACCIÓN: Editar y Eliminar
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Botón Editar
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () {
                        _navigateAndReload(ClassFormScreen(clase: clase));
                      },
                    ),
                    // Botón Eliminar
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteClase(clase),
                    ),
                  ],
                ),
                onTap: () {
                  // ✅ CORRECCIÓN APLICADA: Navegar a los detalles de la clase
                  _navigateAndReload(ClassDetailScreen(clase: clase));
                },
              ),
            );
          },
        );
      },
    );
  }
}