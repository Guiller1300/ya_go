import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../modelos/usuario.dart';
import '../servicios/sesion_servicio.dart';

final usuarioProveedor = StateNotifierProvider<UsuarioNotifier, Usuario?>((ref) {
  final notifier = UsuarioNotifier();
  notifier.cargarUsuario(); // Cargar datos guardados al iniciar
  return notifier;
});

class UsuarioNotifier extends StateNotifier<Usuario?> {
  UsuarioNotifier() : super(null);

  // Cargar usuario desde el almacenamiento seguro
  Future<void> cargarUsuario() async {
    final usuario = await SesionServicio.obtenerUsuario();
    if (usuario != null) {
      state = usuario;
      print('[SESSION] Usuario cargado: ${usuario.nombre ?? usuario.email}');
    }
  }

  // Guardar usuario + token
  Future<void> establecerUsuario(Usuario usuario, {String? token}) async {
    state = usuario;

    // Si no se proporciona token (ej. actualización de perfil), mantener el actual
    String tokenFinal = token ?? '';
    if (token == null) {
      final tokenActual = await SesionServicio.obtenerToken();
      tokenFinal = tokenActual ?? '';
    }

    await SesionServicio.guardarSesion(
      token: tokenFinal,
      email: usuario.email,
      rol: usuario.roles.isNotEmpty ? usuario.roles.first : 'Cliente',
      userId: usuario.id,
      nombre: usuario.nombre,
      apellido: usuario.apellido,
      telefono: usuario.telefono,
      fotoUrl: usuario.fotoUrl,
    );
    print('[SESSION] Usuario guardado: ${usuario.nombre ?? usuario.email}');
  }

  // Limpiar sesión
  void limpiarUsuario() {
    state = null;
  }
}
