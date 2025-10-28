import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'google_auth_servicio.dart';

class SesionServicio {
  static const String _tokenKey = 'token';
  static const String _emailKey = 'usuarioEmail';
  static const String _rolKey = 'usuarioRol';

  // Guardar sesión
  static Future<void> guardarSesion({
    required String token,
    required String email,
    required String rol,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_emailKey, email);
    await prefs.setString(_rolKey, rol);
  }

  // Obtener token
  static Future<String?> obtenerToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Cerrar sesión
  // Cerrar sesión y redirigir
  static Future<void> cerrarSesion(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await GoogleAuthServicio.cerrarSesionGoogle();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sesión cerrada correctamente')),
    );

    if (context.mounted) context.go('/inicio_sesion');
  }

  // Verificar si hay sesión activa
  static Future<bool> haySesionActiva() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    return token != null && token.isNotEmpty;
  }
}
