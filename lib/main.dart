import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

// Importa tus pantallas
import 'presentacion/pantallas/splash_pantalla.dart';
import 'presentacion/pantallas/login_pantalla.dart';
import 'presentacion/pantallas/registro_pantalla.dart';
import 'presentacion/pantallas/inicio_pantalla.dart';
import 'presentacion/pantallas/ingresos_pantalla.dart';
import 'presentacion/pantallas/solicitud_pantalla.dart';
import 'presentacion/pantallas/priorizar_pantalla.dart';
import 'presentacion/pantallas/seguridad_pantalla.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_ES', null); 
  runApp(const ProviderScope(child: YaGo3App()));
}

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashPantalla(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginPantalla(),
    ),
    GoRoute(
      path: '/registro',
      builder: (context, state) => const RegistroPantalla(),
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
