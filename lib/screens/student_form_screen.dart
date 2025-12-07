// lib/screens/student_form_screen.dart

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/estudiante.dart';

class StudentFormScreen extends StatefulWidget {
  // El estudiante es opcional para la edición
  final Estudiante? estudiante; 

  const StudentFormScreen({super.key, this.estudiante});

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _nombre;
  late String _seccion;
  late int _participacionCount;
  
  // Lista de secciones existentes para el Dropdown
  List<String> _existingSections = [];
  
  // Campo de texto para la nueva sección
  final TextEditingController _newSectionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Inicializar campos para edición o creación
    if (widget.estudiante != null) {
      _nombre = widget.estudiante!.nombre;
      _seccion = widget.estudiante!.seccion;
      _participacionCount = widget.estudiante!.participacionCount;
    } else {
      _nombre = '';
      _seccion = '';
      _participacionCount = 0;
    }
    _loadExistingSections();
  }

  // Cargar secciones únicas existentes de la DB
  void _loadExistingSections() async {
    final sections = await DBManager.instance.getUniqueSections();
    setState(() {
      _existingSections = sections;
      // Si estamos creando y ya hay secciones, selecciona la primera por defecto
      if (widget.estudiante == null && sections.isNotEmpty) {
        _seccion = sections.first;
      } else if (widget.estudiante != null && !sections.contains(_seccion)) {
        // Asegurar que la sección actual del estudiante esté en la lista para edición
        _existingSections.add(_seccion);
      }
    });
  }

  void _saveForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      
      // Determinar la sección final (usar la nueva si se ingresó)
      final finalSeccion = _newSectionController.text.isNotEmpty ? _newSectionController.text.trim() : _seccion;

      final newEstudiante = Estudiante(
        id: widget.estudiante?.id,
        nombre: _nombre,
        seccion: finalSeccion,
        participacionCount: _participacionCount,
        claseIds: widget.estudiante?.claseIds ?? [], // Mantener clases existentes
      );

      if (widget.estudiante == null) {
        await DBManager.instance.createEstudiante(newEstudiante); // CORREGIDO: Usar createEstudiante
      } else {
        await DBManager.instance.updateEstudiante(newEstudiante);
      }
      
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _newSectionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.estudiante == null ? 'Registrar Estudiante' : 'Editar Estudiante'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Campo Nombre
              TextFormField(
                initialValue: _nombre,
                decoration: const InputDecoration(labelText: 'Nombre del Estudiante'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, ingrese el nombre.';
                  }
                  return null;
                },
                onSaved: (value) => _nombre = value!,
              ),
              const SizedBox(height: 20),
              
              const Text('Seleccionar o Crear Sección:', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),

              // Dropdown para seleccionar sección existente
              DropdownButtonFormField<String>(
                value: _existingSections.contains(_seccion) ? _seccion : null,
                hint: const Text('Seleccionar sección existente'),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                ),
                items: _existingSections.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _seccion = newValue!;
                    _newSectionController.clear(); // Limpiar el campo si se selecciona del dropdown
                  });
                },
                validator: (value) {
                  if (_newSectionController.text.isEmpty && (value == null || value.isEmpty)) {
                    return 'Debe seleccionar o ingresar una sección.';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 10),
              const Center(child: Text('--- O ---', style: TextStyle(color: Colors.grey))),
              const SizedBox(height: 10),

              // Campo de texto para ingresar nueva sección
              TextFormField(
                controller: _newSectionController,
                decoration: const InputDecoration(labelText: 'Crear Nueva Sección'),
                onChanged: (value) {
                  if (value.isNotEmpty) {
                    setState(() {
                      _seccion = ''; // Deseleccionar el dropdown si se escribe aquí
                    });
                  }
                },
              ),

              const SizedBox(height: 30),

              // Botón de Guardar
              Center(
                child: ElevatedButton(
                  onPressed: _saveForm,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  ),
                  child: Text(widget.estudiante == null ? 'REGISTRAR' : 'GUARDAR CAMBIOS'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}