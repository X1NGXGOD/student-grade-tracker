import 'package:flutter/material.dart';
import 'screens/semesters_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GradeTrackerApp());
}

class GradeTrackerApp extends StatelessWidget {
  const GradeTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Grade Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.light),
        useMaterial3: true,
      ),
      home: const SemestersScreen(),
    );
  }
}
