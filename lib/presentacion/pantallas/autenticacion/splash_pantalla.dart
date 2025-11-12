import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../servicios/sesion_servicio.dart';
import '../../../proveedores/usuario_proveedor.dart';

class SplashPantalla extends ConsumerStatefulWidget {
  const SplashPantalla({super.key});

  @override
  ConsumerState<SplashPantalla> createState() => _SplashPantallaState();
}

class _SplashPantallaState extends ConsumerState<SplashPantalla>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animacion;

  @override
  void initState() {
    super.initState();

    // 🔹 Animación del logo
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _animacion = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    // Verificar sesión después de un pequeño delay
    _verificarSesion();
  }

  Future<void> _verificarSesion() async {
    await Future.delayed(const Duration(seconds: 2)); // animación

    final usuario = await SesionServicio.obtenerUsuario();

    if (!mounted) return;

    if (usuario != null) {
      // 🔹 Inyectamos el usuario al provider global
      ref.read(usuarioProveedor.notifier).state = usuario;

      debugPrint('👤 Sesión detectada: ${usuario.nombre ?? usuario.email}');
      debugPrint('🎭 Roles del usuario: ${usuario.roles}');

      // Redirigir según el rol del usuario
      if (usuario.roles.contains('Conductor')) {
        debugPrint('🚗 Usuario es conductor, redirigiendo a /conductor/inicio');
        context.go('/conductor/inicio');
      } else {
        debugPrint('👤 Usuario es cliente, redirigiendo a /inicio');
        context.go('/inicio');
      }
    } else {
      debugPrint('🚪 Sin sesión previa, redirigiendo al login...');
      context.go('/inicio_sesion');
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
      backgroundColor: const Color(0xFFFBE6EB),
      body: Center(
        child: FadeTransition(
          opacity: _animacion,
          child: Image.asset('assets/images/logotipo.png', width: 180),
        ),
      ),
    );
  }
}
