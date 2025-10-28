import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'api_autenticacion.dart';
import '../modelos/login_respuesta.dart';

class GoogleAuthServicio {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId:
        '598758686955-s14lbdksiaj3grf79d5uakgufjsuv3me.apps.googleusercontent.com',
  );

  static Future<LoginRespuesta?> iniciarSesionConGoogle(
    BuildContext context,
  ) async {
    try {
      // 🔹 Cierra sesión previa de Google para mostrar selector de cuentas
      await _googleSignIn.signOut();

      // 🔹 Inicia sesión
      final cuenta = await _googleSignIn.signIn();

      if (cuenta == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Inicio cancelado')));
        return null;
      }

      // 🔹 Obtiene el token de autenticación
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

      // 🔹 Enviar token al backend ASP.NET Core
      final respuesta = await ApiAutenticacion.loginConGoogle(idToken);

      if (respuesta != null) {
        final storage = const FlutterSecureStorage();
        await storage.write(key: 'token', value: respuesta.token);
        await storage.write(key: 'email', value: respuesta.usuario.email);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Inicio de sesión con Google exitoso'),
          ),
        );

        // 🔹 Redirigir al inicio
        context.go('/inicio');

        return respuesta;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ Error en el inicio de sesión')),
        );
        return null;
      }
    } catch (e) {
      print('Error en GoogleAuthServicio: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
      return null;
    }
  }

  // 🔹 Método para cerrar sesión también en Google (usado al salir de la app)
  static Future<void> cerrarSesionGoogle() async {
    try {
      await _googleSignIn.signOut();
      await _googleSignIn.disconnect();
    } catch (e) {
      print('Error al cerrar sesión de Google: $e');
    }
  }
}
