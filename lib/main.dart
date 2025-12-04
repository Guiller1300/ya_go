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
import 'presentacion/pantallas/autenticacion/login_conductor_pantalla.dart';
import 'presentacion/pantallas/autenticacion/telefono_pantalla.dart';
import 'presentacion/pantallas/autenticacion/verificacion_otp_pantalla.dart';
import 'presentacion/pantallas/autenticacion/splash_pantalla.dart';
import 'presentacion/pantallas/autenticacion/completar_datos_pantalla.dart';

// Modelos
import 'modelos/viaje_model.dart';

// Cliente
import 'presentacion/pantallas/cliente/inicio_pantalla.dart';
import 'presentacion/pantallas/cliente/busqueda_destino_pantalla.dart';
import 'presentacion/pantallas/cliente/seleccionar_punto_mapa_pantalla.dart';
import 'presentacion/pantallas/cliente/resumen_viaje_pantalla.dart';
import 'presentacion/pantallas/cliente/viaje_en_progreso_pantalla.dart';
import 'presentacion/pantallas/cliente/calificacion_pantalla.dart';
import 'presentacion/pantallas/comun/lista_viajes_pantalla.dart';
import 'presentacion/pantallas/comun/detalle_viaje_pantalla.dart';
import 'presentacion/pantallas/cliente/perfil_pasajero_pantalla.dart';
import 'presentacion/pantallas/comun/faq_cliente_pantalla.dart';
import 'presentacion/pantallas/comun/faq_conductor_pantalla.dart';

// Conductor
import 'presentacion/pantallas/conductor/inicio_conductor_pantalla.dart';
import 'presentacion/pantallas/conductor/viaje_aceptado_conductor_pantalla.dart';
import 'presentacion/pantallas/conductor/viaje_en_progreso_conductor_pantalla.dart';
import 'presentacion/pantallas/conductor/perfil_conductor_pantalla.dart';

import 'proveedores/estado_viaje_proveedor.dart';

// ====================
// UTILIDADES
// ====================

String determinarRutaInicio(List<String> roles) {
  if (roles.contains('Conductor')) {
    return '/conductor/inicio';
  }
  return '/inicio';
}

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

    // 🚗 Login para conductores (email + contraseña)
    GoRoute(
      path: '/login_conductor',
      builder: (context, state) => const LoginConductorPantalla(),
    ),

    // 📱 Completar datos después de login con Google
    GoRoute(
      path: '/completar_datos',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;

        return CompletarDatosPantalla(
          token: extra?['token'] ?? '',
          email: extra?['email'] ?? '',
          userId: extra?['userId'],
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
    GoRoute(
      path: '/viaje_en_progreso',
      builder: (context, state) {
        final args = state.extra as Map?;
        return ViajeEnProgresoPantalla(
          idViaje: args?['idViaje'] ?? 0,
          origenLat: args?['origenLat'] ?? 0.0,
          origenLng: args?['origenLng'] ?? 0.0,
          destinoLat: args?['destinoLat'] ?? 0.0,
          destinoLng: args?['destinoLng'] ?? 0.0,
          costo: args?['costo'] ?? 0.0,
        );
      },
    ),
    GoRoute(
      path: '/calificacion',
      builder: (context, state) {
        final args = state.extra as Map?;
        return CalificacionPantalla(
          idViaje: args?['idViaje'] ?? 0,
          nombreConductor: args?['nombreConductor'] ?? 'Conductor',
        );
      },
    ),
    GoRoute(
      path: '/mis_viajes',
      builder: (context, state) => const ListaViajesPantalla(),
    ),
    GoRoute(
      path: '/detalle_viaje',
      builder: (context, state) {
        final viaje = state.extra as Viaje;
        return DetalleViajePantalla(viaje: viaje);
      },
    ),
    GoRoute(
      path: '/perfil_pasajero',
      builder: (context, state) => const PerfilPasajeroPantalla(),
    ),
    GoRoute(
      path: '/faq_cliente',
      builder: (context, state) => const FaqClientePantalla(),
    ),
    GoRoute(
      path: '/faq_conductor',
      builder: (context, state) => const FaqConductorPantalla(),
    ),

    // 🚖 Conductor
    GoRoute(
      path: '/conductor/inicio',
      builder: (context, state) => const InicioConductorPantalla(),
    ),
    GoRoute(
      path: '/conductor/viaje_aceptado',
      builder: (context, state) {
        final viaje = state.extra as Viaje?;
        return ViajeAceptadoConductorPantalla(viaje: viaje!);
      },
    ),
    GoRoute(
      path: '/conductor/viaje_en_progreso',
      builder: (context, state) {
        final viaje = state.extra as Viaje?;
        return ViajeEnProgresoConductorPantalla(viaje: viaje!);
      },
    ),
    GoRoute(
      path: '/conductor/perfil',
      builder: (context, state) => const PerfilConductorPantalla(),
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
      title: 'YA!GO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.pink,
        scaffoldBackgroundColor: Colors.white,
        fontFamily: 'Segoe UI',
      ),
      routerConfig: _router,
      builder: (context, child) {
        return Consumer(
          builder: (context, ref, _) {
            final estado = ref.watch(estadoViajeProvider);
            return Stack(
              children: [
                if (child != null) child,
                if (estado.esperando && estado.mostrarOverlay)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: SafeArea(
                      minimum: const EdgeInsets.only(bottom: 16),
                      child: GestureDetector(
                        onTap: () {
                          _router.push(
                            '/viaje_en_progreso',
                            extra: {
                              'idViaje': estado.idViaje ?? 0,
                              'origenLat': estado.origenLat ?? 0.0,
                              'origenLng': estado.origenLng ?? 0.0,
                              'destinoLat': estado.destinoLat ?? 0.0,
                              'destinoLng': estado.destinoLng ?? 0.0,
                              'costo': estado.costo ?? 0.0,
                            },
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF6C6C), Color(0xFFE91E63)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.18),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.timelapse_rounded,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Text(
                                      'Esperando conductor',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Tocar para volver al viaje',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white70,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_ios,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
