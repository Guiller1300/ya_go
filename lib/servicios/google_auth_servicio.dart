import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:go_router/go_router.dart';
import 'api_autenticacion.dart';
import '../modelos/login_respuesta.dart';
import 'sesion_servicio.dart';
import '../proveedores/usuario_proveedor.dart';
import '../configuracion/app_config.dart';
// ===============================

class GoogleAuthServicio {
  // ===============================
  // 🔐 Configuración del cliente Google
  // ===============================
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    /*serverClientId: '598758686955-s14lbdksiaj3grf79d5uakgufjsuv3me.apps.googleusercontent.com',*/
    serverClientId: AppConfig.googleClientId,
  );

  // ===============================
  // 🚀 Iniciar sesión con Google
  // ===============================
  static Future<LoginRespuesta?> iniciarSesionConGoogle(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      // 🔹 Cerrar sesión anterior (para volver a elegir cuenta)
      await _googleSignIn.signOut();

      // 🔹 Mostrar selector de cuenta
      final cuenta = await _googleSignIn.signIn();
      if (cuenta == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Inicio cancelado')));
        return null;
      }

      // 🔹 Obtener token de autenticación
      final auth = await cuenta.authentication;
      final idToken = auth.idToken;
      if (idToken == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo obtener el token de Google'),
          ),
        );
        return null;
      }

      // ===========================================================
      // 📡 Enviar token al backend ASP.NET Core
      // ===========================================================
      final respuesta = await ApiAutenticacion.loginConGoogle(idToken);
      if (respuesta == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Error en el inicio de sesión con Google'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return null;
      }

      final usuario = respuesta.usuario;
      final email = usuario.email;
      final rol = usuario.roles.isNotEmpty ? usuario.roles.first : 'Cliente';
      final telefono = usuario.telefono ?? '';

      // ===========================================================
      // ⚠️ Si el usuario NO tiene teléfono → redirigir a completar datos
      // ===========================================================
      if (telefono.isEmpty) {
        debugPrint('⚠️ Usuario sin número, redirigiendo a completar_datos...');

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Completa tu número de teléfono para continuar 📱'),
              backgroundColor: Colors.orangeAccent,
            ),
          );

          context.go(
            '/completar_datos',
            extra: {
              'token': respuesta.token,
              'email': email,
              'rol': rol,
              'userId': usuario.id,
              'nombre': usuario.nombre,
              'apellido': usuario.apellido,
            },
          );
        }

        return null; // ⛔️ No guardamos sesión todavía
      }

      // ===========================================================
      // ✅ Si ya tiene teléfono, guardar sesión completa
      // ===========================================================
      await SesionServicio.guardarSesion(
        token: respuesta.token,
        email: email,
        rol: rol,
        userId: usuario.id,
        nombre: usuario.nombre,
        apellido: usuario.apellido,
        telefono: usuario.telefono,
        fotoUrl: usuario.fotoUrl,
      );

      // ✅ Actualizar el provider global (para que el menú tenga datos)
      ref
          .read(usuarioProveedor.notifier)
          .establecerUsuario(usuario, token: respuesta.token);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Sesión iniciada correctamente con Google'),
            backgroundColor: Colors.green,
          ),
        );
        context.go('/inicio');
      }

      return respuesta;
    } catch (e) {
      debugPrint('⚠️ Error en GoogleAuthServicio: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚠️ Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return null;
    }
  }

  // ===============================
  // 🚪 Cerrar sesión de Google
  // ===============================
  static Future<void> cerrarSesionGoogle() async {
    try {
      await _googleSignIn.signOut();
      await _googleSignIn.disconnect();
      debugPrint('🔒 Sesión de Google cerrada correctamente');
    } catch (e) {
      debugPrint('⚠️ Error al cerrar sesión de Google: $e');
    }
  }
}
