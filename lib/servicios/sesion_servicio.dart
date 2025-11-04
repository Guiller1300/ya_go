import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'google_auth_servicio.dart';

class SesionServicio {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'token';
  static const _emailKey = 'usuarioEmail';
  static const _rolKey = 'usuarioRol';

  // Guardar sesión
  static Future<void> guardarSesion({
    required String token,
    required String email,
    required String rol,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _emailKey, value: email);
    await _storage.write(key: _rolKey, value: rol);
  }

  // Obtener token
  static Future<String?> obtenerToken() async {
    return await _storage.read(key: _tokenKey);
  }

  // Verificar si hay sesión activa
  static Future<bool> haySesionActiva() async {
    final token = await _storage.read(key: _tokenKey);
    return token != null && token.isNotEmpty;
  }

  // Cerrar sesión y redirigir
  static Future<void> cerrarSesion(BuildContext context) async {
    await _storage.deleteAll();
    await GoogleAuthServicio.cerrarSesionGoogle();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sesión cerrada correctamente')),
    );

    if (context.mounted) context.go('/inicio_sesion');
  }
}
