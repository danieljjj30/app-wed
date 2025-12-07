import 'package:flutter/material.dart';
// Importamos todas las vistas necesarias
import 'dashboard_screen.dart';
import 'report_screen.dart'; 
import 'class_list_screen.dart';
import 'student_list_screen.dart';
// Importamos las pantallas de formulario para el FAB
import 'class_form_screen.dart';
import 'student_form_screen.dart';

class MainContainerScreen extends StatefulWidget {
  const MainContainerScreen({super.key});

  @override
  State<MainContainerScreen> createState() => _MainContainerScreenState();
}

class _MainContainerScreenState extends State<MainContainerScreen> {
  int _selectedIndex = 0;

  // Lista de widgets reordenada: Reportes es el último (Index 3)
  static final List<Widget> _widgetOptions = <Widget>[
    const DashboardScreen(),     // Index 0: Inicio
    const ClassListScreen(),     // Index 1: Clases (Lista)
    const StudentListScreen(),   // Index 2: Estudiantes (Lista)
    const ReportScreen(),        // Index 3: Reportes
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
  
  // Lógica del FAB para mostrar opciones de añadir
  void _showFabOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext bc) {
        return Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.class_),
              title: const Text('Añadir Nueva Clase'),
              onTap: () {
                Navigator.pop(bc);
                // Navega al formulario y recarga la vista al regresar
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ClassFormScreen()),
                ).then((_) {
                  setState(() {});
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_add),
              title: const Text('Añadir Nuevo Estudiante'),
              onTap: () {
                Navigator.pop(bc);
                // Navega al formulario y recarga la vista al regresar
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const StudentFormScreen()),
                ).then((_) {
                  setState(() {});
                });
              },
            ),
          ],
        );
      },
    );
  }

  // Lógica para determinar el título de la AppBar
  String _getAppBarTitle(int index) {
    switch (index) {
      case 0:
        return 'Portal de Administración';
      case 1:
        return 'Lista de Clases Activas';
      case 2:
        return 'Lista de Estudiantes';
      case 3:
        return 'Reportes de Clases';
      default:
        return 'Gestión Docente';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: Text(_getAppBarTitle(_selectedIndex)),
          elevation: 0,
        ),
        
        body: Center(
          child: _widgetOptions.elementAt(_selectedIndex),
        ),
        
        // BARRA DE NAVEGACIÓN INFERIOR (4 PESTAÑAS)
        bottomNavigationBar: BottomNavigationBar(
          items: const <BottomNavigationBarItem>[
            // Index 0: Inicio/Dashboard
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Inicio',
            ),
            // Index 1: Clases (Lista)
            BottomNavigationBarItem(
              icon: Icon(Icons.leaderboard),
              label: 'Clases',
            ),
            // Index 2: Estudiantes (Lista)
            BottomNavigationBarItem(
              icon: Icon(Icons.people),
              label: 'Estudiantes',
            ),
            // Index 3: Reportes (¡Último!)
            BottomNavigationBarItem(
              icon: Icon(Icons.assessment),
              label: 'Reportes',
            ),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: Theme.of(context).primaryColor,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed, 
          onTap: _onItemTapped,
        ),
        
        // Botón flotante para opciones de añadir
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showFabOptions(context),
          child: const Icon(Icons.add),
        ),
    );
  }
}