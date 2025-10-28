import 'package:go_router/go_router.dart';
import '../../presentacion/pantallas/cliente/inicio_pantalla.dart';
import '../../presentacion/pantallas/ingresos_pantalla.dart';
import '../../presentacion/pantallas/solicitud_pantalla.dart';
import '../../presentacion/pantallas/priorizar_pantalla.dart';
import '../../presentacion/pantallas/seguridad_pantalla.dart';

final appRutas = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/',
      redirect: (_, __) => '/login', // 👈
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
    // Aquí agregaremos más rutas después (inicio, mapa, perfil, etc.)
  ],
);
