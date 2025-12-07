import 'package:flutter/material.dart';
// Importamos las dos vistas principales
import 'dashboard_screen.dart';
import 'report_screen.dart'; 

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Lista de widgets para las pestañas de navegación
  static const List<Widget> _widgetOptions = <Widget>[
    DashboardScreen(),
    ReportScreen(), 
    // Puedes agregar más pantallas aquí si es necesario
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // La AppBar se maneja en el Scaffold principal para que el título cambie con la vista.
    String appBarTitle;
    if (_selectedIndex == 0) {
      appBarTitle = 'Portal de Administración';
    } else {
      appBarTitle = 'Reportes de Clases Finalizadas';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
        elevation: 0,
      ),
      // Muestra la pantalla seleccionada actualmente
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      
      // Botón flotante para acciones rápidas (ej. Añadir clase/estudiante)
      // Nota: El FAB (Floating Action Button) generalmente se ubica aquí 
      // y su acción debe ser contextual a la pestaña activa. 
      // Por simplicidad, lo dejamos sin funcionalidad por ahora.
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Implementar aquí la lógica para añadir (clase o estudiante)
          // dependiendo de la pestaña o mostrando un modal de selección.
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Acción de añadir pendiente')),
          );
        },
        child: const Icon(Icons.add),
      ),

      // Barra de navegación inferior
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          // Pestaña 1: Inicio / Dashboard
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Inicio',
          ),
          // Pestaña 2: Reportes de Clases Finalizadas
          BottomNavigationBarItem(
            icon: Icon(Icons.assessment),
            label: 'Reportes',
          ),
        ],
        currentIndex: _selectedIndex,
        // Usamos el color primario del tema para el ítem seleccionado
        selectedItemColor: Theme.of(context).primaryColor, 
        unselectedItemColor: Colors.grey, // Color para ítems no seleccionados
        onTap: _onItemTapped,
      ),
    );
  }
}