import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

// Importa tus pantallas
import 'presentacion/pantallas/splash_pantalla.dart';
import 'presentacion/pantallas/inicio_pantalla.dart';
import 'presentacion/pantallas/ingresos_pantalla.dart';
import 'presentacion/pantallas/solicitud_pantalla.dart';
import 'presentacion/pantallas/priorizar_pantalla.dart';
import 'presentacion/pantallas/seguridad_pantalla.dart';

import 'presentacion/pantallas/telefono_pantalla.dart';
import 'presentacion/pantallas/verificacion_otp_pantalla.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_ES', null);
  runApp(const ProviderScope(child: YaGo3App()));
}

final _router = GoRouter(
  initialLocation: '/telefono',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashPantalla(),
    ),
    GoRoute(
      path: '/inicio',
      builder: (context, state) => const InicioPantalla(),
    ),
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
    GoRoute(
      path: '/seguridad',
      builder: (context, state) => const SeguridadPantalla(),
    ),
    GoRoute(
      path: '/telefono',
      builder: (context, state) => const TelefonoPantalla(),
    ),
    GoRoute(
      path: '/verificar-otp/:telefono',
      builder: (context, state) {
        final telefono = state.pathParameters['telefono']!;
        return VerificacionOtpPantalla(telefono: telefono);
      },
    ),
  ],
);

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
