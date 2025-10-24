import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../modelos/usuario.dart'; // Asegúrate que apunta al archivo correcto

// Provider de estado para el usuario autenticado
final usuarioProveedor = StateNotifierProvider<UsuarioNotifier, Usuario?>((
  ref,
) {
  return UsuarioNotifier();
});

class UsuarioNotifier extends StateNotifier<Usuario?> {
  UsuarioNotifier() : super(null);

  /// Guarda el usuario autenticado (objeto completo)
  void establecerUsuario(Usuario usuario) {
    state = usuario;
  }

  /// Limpia la sesión (logout)
  void limpiarUsuario() {
    state = null;
  }
}
