import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

class SplashPantalla extends StatefulWidget {
  const SplashPantalla({super.key});

  @override
  State<SplashPantalla> createState() => _SplashPantallaState();
}

class _SplashPantallaState extends State<SplashPantalla>
    with SingleTickerProviderStateMixin {
  final storage = const FlutterSecureStorage();
  late AnimationController _controller;
  late Animation<double> _animacion;

  @override
  void initState() {
    super.initState();

    // 🔹 Animación del logo (fade in)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _animacion = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    _verificarSesion();
  }

  Future<void> _verificarSesion() async {
    await Future.delayed(const Duration(seconds: 3));

    final token = await storage.read(key: 'token');

    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      context.go('/inicio'); // 🔹 Ya autenticado
    } else {
      context.go('/inicio_sesion'); // 🔹 No autenticado
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBE6EB), // rosado claro
      body: Center(
        child: FadeTransition(
          opacity: _animacion,
          child: Image.asset('assets/images/logotipo.png', width: 180),
        ),
      ),
    );
  }
}
