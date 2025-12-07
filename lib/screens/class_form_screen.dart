// lib/screens/class_form_screen.dart

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/clase.dart';

class ClassFormScreen extends StatefulWidget {
  // 1. Añadir el parámetro 'clase' para soportar la edición.
  final Clase? clase;

  // 2. Ajustar el constructor para recibir 'clase'.
  const ClassFormScreen({super.key, this.clase});

  @override
  State<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends State<ClassFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _codigoController = TextEditingController();

  String _nombre = '';
  String _codigo = '';
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  
  bool get isEditing => widget.clase != null;

  @override
  void initState() {
    super.initState();
    // Lógica para inicializar campos si estamos EDITANDO
    if (isEditing) {
      final clase = widget.clase!;
      _nombreController.text = clase.nombre;
      _codigoController.text = clase.codigo;
      
      // Convertir las cadenas de fecha a objetos DateTime para inicializar
      _fechaInicio = DateTime.tryParse(clase.fechaInicio);
      _fechaFin = DateTime.tryParse(clase.fechaFin);
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? initialDate = (isStartDate ? _fechaInicio : _fechaFin) ?? DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (!mounted) return;

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _fechaInicio = picked;
        } else {
          _fechaFin = picked;
        }
      });
    }
  }

  void _saveClass() async {
    if (_formKey.currentState!.validate() && _fechaInicio != null && _fechaFin != null) {
      _formKey.currentState!.save();
      
      // Crear el objeto Clase
      final claseToSave = Clase(
        id: isEditing ? widget.clase!.id : null, // Mantener el ID si estamos editando
        nombre: _nombre,
        codigo: _codigo,
        // Conversión a String para el modelo y la DB
        fechaInicio: _fechaInicio!.toIso8601String().substring(0, 10), 
        fechaFin: _fechaFin!.toIso8601String().substring(0, 10),
      );

      if (isEditing) {
        // Lógica de EDICIÓN
        await DBManager.instance.updateClase(claseToSave);
      } else {
        // Lógica de CREACIÓN
        await DBManager.instance.createClase(claseToSave); // CORREGIDO: Usar createClase
      }
      
      if (!mounted) return; 

      Navigator.pop(context);
    } else if (_fechaInicio == null || _fechaFin == null) {
        // Muestra un SnackBar si faltan las fechas
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Por favor, selecciona las fechas de inicio y fin.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Título dinámico
        title: Text(isEditing ? 'Editar Clase: ${widget.clase!.nombre}' : 'Añadir Nueva Clase'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Input Nombre
              TextFormField(
                controller: _nombreController, // Usar controlador para edición
                decoration: const InputDecoration(labelText: 'Nombre de la Clase'),
                validator: (value) => value!.isEmpty ? 'Por favor, ingrese un nombre.' : null,
                onSaved: (value) => _nombre = value!,
              ),
              const SizedBox(height: 10),
              // Input Código
              TextFormField(
                controller: _codigoController, // Usar controlador para edición
                decoration: const InputDecoration(labelText: 'Código (Ej: MAT201)'),
                validator: (value) => value!.isEmpty ? 'Por favor, ingrese un código.' : null,
                onSaved: (value) => _codigo = value!,
              ),
              const SizedBox(height: 20),

              // DatePicker Fecha Inicio
              ListTile(
                title: Text(_fechaInicio == null
                    ? 'Fecha de Inicio'
                    : 'Inicio: ${_fechaInicio!.toIso8601String().substring(0, 10)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, true),
              ),
              // DatePicker Fecha Fin
              ListTile(
                title: Text(_fechaFin == null
                    ? 'Fecha de Fin'
                    : 'Fin: ${_fechaFin!.toIso8601String().substring(0, 10)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, false),
              ),
              const SizedBox(height: 30),
              
              ElevatedButton.icon(
                onPressed: _saveClass,
                icon: const Icon(Icons.save),
                // Texto de botón dinámico
                label: Text(isEditing ? 'Guardar Cambios' : 'Guardar Clase'), 
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}