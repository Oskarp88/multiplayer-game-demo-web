// main.dart
// Demo Flutter para vender tu backend de juego online.
// Incluye: login, register, home, buscar rival, sala de juego TicTacToe,
// chat lateral y tiempo por turno.
//
// Dependencias sugeridas en pubspec.yaml:
//   http: ^1.2.1
//   shared_preferences: ^2.2.3
//
// Ajusta API_BASE_URL a tu backend.
// Este demo funciona como vitrina comercial: muestra el flujo completo.


import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:multiplayer_demo/pages/splash/splash_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: child,
        );
      },
      child: const SplashPage(),
    );
  }
}