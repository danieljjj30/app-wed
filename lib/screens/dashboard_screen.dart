// lib/screens/dashboard_screen.dart

import 'package:flutter/material.dart';
import '../db/db_manager.dart';
import '../models/clase.dart';
import '../models/estudiante.dart';
import 'class_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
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

  void _navigateAndReload(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
    _loadData(); 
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
          } else if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Datos no disponibles.'));
          }

          final List<Clase> clases = snapshot.data![0];
          final List<Estudiante> estudiantes = snapshot.data![1];
          final int totalParticipaciones = estudiantes.fold(0, (sum, item) => sum + item.participacionCount);

          // 1. CALCULAR PARTICIPACIONES POR CLASE
          final Map<int, int> classParticipationMap = {};
          for (var clase in clases) {
            if (clase.id != null) {
              final totalClassParticipation = estudiantes
                  .where((student) => student.claseIds.contains(clase.id!))
                  .fold(0, (sum, student) => sum + student.participacionCount);
              classParticipationMap[clase.id!] = totalClassParticipation;
            }
          }

          // 2. Usamos Stack para superponer el fondo y el contenido
          return Stack( 
            children: [
              // Fondo de Pantalla (Background Image)
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      // Ruta del fondo de pantalla
                      image: AssetImage('assets/background-azul.jpeg'), 
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              
              // Contenido principal (ScrollView)
              SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // 1. Tarjeta de Perfil
                    Card(
                      // Hacer la tarjeta semi-transparente para que se vea el fondo
                      color: Colors.white.withOpacity(0.9), 
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(10),
                        leading: CircleAvatar(
                          backgroundColor: const Color.fromARGB(255, 0, 37, 160),
                          // CORRECCIÓN: Usar AssetImage para la foto de perfil
                          backgroundImage: const AssetImage('assets/profile-arturo.jpeg'), 
                          radius: 30,
                        ),
                        title: const Text('Arturo Pérez', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        subtitle: const Text('Administrador / Profesor'),
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // 2. Métricas Generales
                    const Text(
                      'Valores Generales',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _MetricCard(icon: Icons.class_outlined, title: 'Clases Totales', value: clases.length.toString()),
                        _MetricCard(icon: Icons.people_outline, title: 'Estudiantes', value: estudiantes.length.toString()),
                        _MetricCard(icon: Icons.star_outline, title: 'Participaciones', value: totalParticipaciones.toString()),
                        _MetricCard(icon: Icons.layers_outlined, title: 'Secciones Únicas', value: estudiantes.map((e) => e.seccion).toSet().length.toString()),
                      ],
                    ),
                    
                    const SizedBox(height: 30),
                    
                    // 3. Lista de Clases Recientes
                    const Text(
                      'Mis Clases',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    
                    clases.isEmpty
                        ? const Center(child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: Text('No hay clases registradas. ¡Usa el botón "+" para empezar!'),
                            ))
                        : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: clases.length,
                              itemBuilder: (context, index) {
                                final clase = clases[index];
                                final int participationCount = clase.id != null ? classParticipationMap[clase.id!] ?? 0 : 0;

                                return Card(
                                  // Hacer la tarjeta semi-transparente para que se vea el fondo
                                  color: Colors.white.withOpacity(0.9), 
                                  child: ListTile(
                                    leading: const Icon(Icons.school, color: Color(0xFF5E35B1)),
                                    title: Text(clase.nombre),
                                    subtitle: Text('Código: ${clase.codigo} | Participaciones: $participationCount'),
                                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                    onTap: () {
                                      _navigateAndReload(ClassDetailScreen(clase: clase));
                                    },
                                  ),
                                );
                              },
                            ),
                  ],
                ),
              ),
            ],
          );
        },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _MetricCard({required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 30, color: Theme.of(context).primaryColor),
            Text(
              value,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}