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
}
