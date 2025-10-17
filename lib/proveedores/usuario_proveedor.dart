import 'package:flutter_riverpod/flutter_riverpod.dart';

// Modelo de usuario simple
class Usuario {
  final String nombre;
  final String correo;

  Usuario({required this.nombre, required this.correo});
}

// Provider de estado para el usuario autenticado
final usuarioProveedor =
    StateNotifierProvider<UsuarioNotifier, Usuario?>((ref) {
  return UsuarioNotifier();
});

class UsuarioNotifier extends StateNotifier<Usuario?> {
  UsuarioNotifier() : super(null);

  void establecerUsuario(String nombre, String correo) {
    state = Usuario(nombre: nombre, correo: correo);
  }

  void limpiarUsuario() {
    state = null;
  }
}
