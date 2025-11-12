import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // 👈 agregado

// ====================
// IMPORTACIONES
// ====================

// Autenticación
import 'presentacion/pantallas/autenticacion/login_opciones_pantalla.dart';
import 'presentacion/pantallas/autenticacion/telefono_pantalla.dart';
import 'presentacion/pantallas/autenticacion/verificacion_otp_pantalla.dart';
import 'presentacion/pantallas/autenticacion/splash_pantalla.dart';
import 'presentacion/pantallas/autenticacion/completar_datos_pantalla.dart';

// Cliente
import 'presentacion/pantallas/cliente/inicio_pantalla.dart';
import 'presentacion/pantallas/cliente/busqueda_destino_pantalla.dart';
import 'presentacion/pantallas/cliente/seleccionar_punto_mapa_pantalla.dart';
import 'presentacion/pantallas/cliente/resumen_viaje_pantalla.dart';

// ====================
// FUNCIÓN PRINCIPAL
// ====================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");

  // Localización
  await initializeDateFormatting('es_ES', null);

  runApp(const ProviderScope(child: YaGo3App()));
}

// ====================
// CONFIGURACIÓN DE RUTAS
// ====================

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashPantalla(),
    ),

    // 🔐 Pantalla con opciones: OTP (correo+tel) y Google
    GoRoute(
      path: '/inicio_sesion',
      builder: (context, state) => const LoginOpcionesPantalla(),
    ),

    // 📱 Completar datos después de login con Google
    GoRoute(
      path: '/completar_datos',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;

        return CompletarDatosPantalla(
          token: extra?['token'] ?? '',
          email: extra?['email'] ?? '',
          nombre: extra?['nombre'],
          apellido: extra?['apellido'],
          rol: extra?['rol'],
        );
      },
    ),

    // 🔑 Teléfono
    GoRoute(
      path: '/telefono',
      builder: (context, state) => const TelefonoPantalla(),
    ),

    // OTP: verificación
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

    // 🚖 Cliente
    GoRoute(
      path: '/inicio',
      builder: (context, state) => const InicioPantalla(),
    ),
    GoRoute(
      path: '/busqueda_destino',
      builder: (context, state) => const BusquedaDestinoPantalla(),
    ),
    GoRoute(
      path: '/seleccionar_punto_mapa',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;

        return SeleccionarPuntoMapaPantalla(
          latInicial: extra?['lat'],
          lngInicial: extra?['lng'],
          direccionInicial: extra?['direccion'],
        );
      },
    ),
    GoRoute(
      path: '/resumen_viaje',
      builder: (context, state) {
        final args = state.extra as Map?;
        return ResumenViajePantalla(
          origenLat: args?['origenLat'],
          origenLng: args?['origenLng'],
          destinoLat: args?['destinoLat'],
          destinoLng: args?['destinoLng'],
        );
      },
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
