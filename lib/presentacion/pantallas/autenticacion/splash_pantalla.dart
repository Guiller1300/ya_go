import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../servicios/sesion_servicio.dart';
import '../../../servicios/api_viajes.dart';
import '../../../proveedores/usuario_proveedor.dart';
import '../../../proveedores/estado_viaje_proveedor.dart';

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

      // 🔍 Verificar si hay un viaje activo
      final viajeActivo = await ApiViajes.obtenerViajeActivo();

      if (!mounted) return;

      if (viajeActivo != null) {
        debugPrint('🚗 Viaje activo detectado al iniciar app: ${viajeActivo.idViaje}');

        // Determinar si el usuario es conductor o cliente en este viaje
        final userId = await SesionServicio.obtenerUserId();

        if (!mounted) return;

        final esConductor = viajeActivo.idConductor == userId;

        if (esConductor) {
          // 🚗 Conductor - Redirigir según el estado del viaje
          debugPrint('🚕 Usuario es el conductor del viaje activo');

          if (viajeActivo.estado == 'Aceptado') {
            // Conductor va camino al origen
            context.go('/conductor/viaje_aceptado', extra: viajeActivo);
          } else if (viajeActivo.estado == 'EnCurso') {
            // Viaje en progreso
            context.go('/conductor/viaje_en_progreso', extra: viajeActivo);
          } else {
            // Pendiente - ir al inicio del conductor
            context.go('/conductor/inicio');
          }
        } else {
          // 👤 Cliente - Redirigir a la pantalla de viaje en progreso
          debugPrint('👤 Usuario es el cliente del viaje activo');

          // Configurar el estado del viaje en el provider
          ref.read(estadoViajeProvider.notifier).iniciarEspera(
            idViaje: viajeActivo.idViaje!,
            origenLat: viajeActivo.origenLat,
            origenLng: viajeActivo.origenLng,
            destinoLat: viajeActivo.destinoLat,
            destinoLng: viajeActivo.destinoLng,
            costo: viajeActivo.costo,
          );

          context.go('/viaje_en_progreso', extra: {
            'idViaje': viajeActivo.idViaje,
            'origenLat': viajeActivo.origenLat,
            'origenLng': viajeActivo.origenLng,
            'destinoLat': viajeActivo.destinoLat,
            'destinoLng': viajeActivo.destinoLng,
            'costo': viajeActivo.costo,
          });
        }
      } else {
        // No hay viaje activo, redirigir a la pantalla de inicio según rol
        if (usuario.roles.contains('Conductor')) {
          debugPrint('🚗 Usuario es conductor, redirigiendo a /conductor/inicio');
          context.go('/conductor/inicio');
        } else {
          debugPrint('👤 Usuario es cliente, redirigiendo a /inicio');
          context.go('/inicio');
        }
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
