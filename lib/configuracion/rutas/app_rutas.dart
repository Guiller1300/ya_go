import 'package:go_router/go_router.dart';
import '../../presentacion/pantallas/cliente/inicio_pantalla.dart';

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

    // Aquí agregaremos más rutas después (inicio, mapa, perfil, etc.)
  ],
);
