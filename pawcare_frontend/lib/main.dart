import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const PawCareApp());
}

class PawCareApp extends StatelessWidget {
  const PawCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PawCare AI',
      debugShowCheckedModeBanner: false,
      home: const LoginScreen(),
    );
  }
}