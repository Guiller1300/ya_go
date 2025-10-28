import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

// ====================
// IMPORTACIONES
// ====================

// Autenticación
import 'presentacion/pantallas/autenticacion/login_opciones_pantalla.dart';
import 'presentacion/pantallas/autenticacion/telefono_pantalla.dart';
import 'presentacion/pantallas/autenticacion/verificacion_otp_pantalla.dart';
import 'presentacion/pantallas/autenticacion/splash_pantalla.dart';

// Cliente
import 'presentacion/pantallas/cliente/inicio_pantalla.dart';
import 'presentacion/pantallas/cliente/menu_lateral_cliente.dart';
import 'presentacion/pantallas/cliente/navbar_superior.dart';

// Otras pantallas
import 'presentacion/pantallas/ingresos_pantalla.dart';
import 'presentacion/pantallas/solicitud_pantalla.dart';
import 'presentacion/pantallas/priorizar_pantalla.dart';
import 'presentacion/widgets/cerrar_sesion_pantalla.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_ES', null);
  runApp(const ProviderScope(child: YaGo3App()));
}

// ====================
// CONFIGURACIÓN DE RUTAS
// ====================

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    // Splash
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashPantalla(),
    ),

    // Login / OTP
    GoRoute(
      path: '/inicio_sesion',
      builder: (context, state) => const InicioSesionPantalla(),
    ),
    GoRoute(
      path: '/telefono',
      builder: (context, state) => const TelefonoPantalla(),
    ),
    GoRoute(
      path: '/verificar_otp',
      builder: (context, state) {
        final args = state.extra as Map?;
        return VerificacionOtpPantalla(
          correo: args?['correo'] ?? '',
          telefono: args?['telefono'] ?? '',
        );
      },
    ),

    // Cliente
    GoRoute(
      path: '/inicio',
      builder: (context, state) => const InicioPantalla(),
    ),

    // Otras pantallas
    GoRoute(
      path: '/ingresos',
      builder: (context, state) => const IngresosPantalla(),
    ),
    GoRoute(
      path: '/solicitud',
      builder: (context, state) => const SolicitudPantalla(),
    ),
    GoRoute(
      path: '/priorizar',
      builder: (context, state) => const PriorizarPantalla(),
    ),

    // Cerrar sesión
    GoRoute(
      path: '/cerrar_sesion',
      builder: (context, state) => const CerrarSesionPantalla(),
    ),
  ],
);

// ====================
// APP PRINCIPAL
// ====================

class YaGo3App extends StatelessWidget {
  const YaGo3App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'YA!GO3',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.pink,
        scaffoldBackgroundColor: Colors.white,
        fontFamily: 'Segoe UI',
      ),
      routerConfig: _router,
    );
  }
}
