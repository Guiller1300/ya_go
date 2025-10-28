import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

class SplashPantalla extends StatefulWidget {
  const SplashPantalla({super.key});

  @override
  State<SplashPantalla> createState() => _SplashPantallaState();
}

class _SplashPantallaState extends State<SplashPantalla> {
  final storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _verificarSesion();
  }

  Future<void> _verificarSesion() async {
    await Future.delayed(const Duration(seconds: 3)); // tiempo del logo

    final token = await storage.read(key: 'token');

    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      // 🔹 Si el usuario ya inició sesión antes → directo a inicio
      context.go('/inicio');
    } else {
      // 🔹 Si no hay token → va al login
      context.go('/inicio_sesion');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color.fromARGB(255, 251, 230, 235), // rosado claro
      body: Center(
        child: Image(
          image: AssetImage('assets/images/logotipo.png'),
          width: 180,
        ),
      ),
    );
  }
}
