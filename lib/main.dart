import 'package:flutter/material.dart';
import 'db/db_manager.dart';
import 'screens/main_container_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DBManager.instance.database;
  
  runApp(const ClassManagerApp());
}

class ClassManagerApp extends StatelessWidget {
  const ClassManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryDeepPurple = Color(0xFF5E35B1);
    
    return MaterialApp(
      title: 'Gestor de Clases Offline (Flutter)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryDeepPurple,
          primary: primaryDeepPurple,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryDeepPurple,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: primaryDeepPurple,
          foregroundColor: Colors.white,
        ),
        cardTheme: const CardThemeData( 
          elevation: 2,
        ), 
      ),
      home: const MainContainerScreen(),
    );
  }
}