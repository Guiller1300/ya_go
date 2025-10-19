// autenticacion_proveedor.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../modelos/login_respuesta.dart';
import '../modelos/login_solicitud.dart';
import '../servicios/api_autenticacion.dart';

/// Proveedor global de autenticación que expone el estado y métodos para el login.
final autenticacionProveedor =
    StateNotifierProvider<AutenticacionNotifier, AsyncValue<LoginRespuesta?>>(
      (ref) => AutenticacionNotifier(),
    );

/// Notificador encargado de manejar la lógica de autenticación y el estado.
class AutenticacionNotifier extends StateNotifier<AsyncValue<LoginRespuesta?>> {
  AutenticacionNotifier() : super(const AsyncValue.data(null));

  /// Método para iniciar sesión. Cambia el estado a loading, éxito o error.
  Future<void> iniciarSesion(LoginSolicitud solicitud) async {
    state = const AsyncValue.loading();

    try {
      final respuesta = await ApiAutenticacion.iniciarSesion(solicitud);

      if (respuesta != null) {
        state = AsyncValue.data(respuesta);
      } else {
        state = AsyncValue.error(
          'Credenciales incorrectas o error en la API',
          StackTrace.current,
        );
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Método para cerrar sesión (resetea el estado).
  void cerrarSesion() {
    state = const AsyncValue.data(null);
  }
}

/*
DALKY
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Creamos un modelo de respuesta para poder retornar datos:
class RespuestaAutenticacion {
  final bool exito;
  final String mensaje;

  RespuestaAutenticacion({
    required this.exito,
    required this.mensaje,
  });
}

final autenticacionProveedor = StateNotifierProvider<AutenticacionNotifier, bool>(
  (ref) => AutenticacionNotifier(),
);

class AutenticacionNotifier extends StateNotifier<bool> {
  AutenticacionNotifier() : super(false); // false = no autenticado

  // Ahora este método retorna Future<RespuestaAutenticacion>
  Future<RespuestaAutenticacion> iniciarSesion(String correo, String contrasena) async {
    // Aquí podrías integrar lógica real con API
    // Simulamos un retraso de red
    await Future.delayed(const Duration(seconds: 1));

    if (correo == 'admin@example.com' && contrasena == '1234') {
      state = true;
      return RespuestaAutenticacion(
        exito: true,
        mensaje: 'Inicio de sesión exitoso',
      );
    } else {
      state = false;
      return RespuestaAutenticacion(
        exito: false,
        mensaje: 'Credenciales incorrectas',
      );
    }
  }

  void cerrarSesion() {
    state = false;
  }
}*/
