import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'google_auth_servicio.dart';
import '../modelos/usuario.dart';

class SesionServicio {
  // Almacenamiento seguro para la sesión
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: false,
    ),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // Claves
  static const _tokenKey = 'token';
  static const _userIdKey = 'usuarioId';
  static const _emailKey = 'usuarioEmail';
  static const _rolKey = 'usuarioRol';
  static const _nombreKey = 'usuarioNombre';
  static const _apellidoKey = 'usuarioApellido';
  static const _telefonoKey = 'usuarioTelefono';
  static const _fotoKey = 'usuarioFotoUrl';

  // Guardar sesión completa
  static Future<void> guardarSesion({
    required String token,
    required String email,
    required String rol,
    String? userId,
    String? nombre,
    String? apellido,
    String? telefono,
    String? fotoUrl,
  }) async {
    if (token.isEmpty) {
      debugPrint('[WARN] Guardando sesion con token vacio');
    }
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _emailKey, value: email);
    await _storage.write(key: _rolKey, value: rol);
    if (userId != null) await _storage.write(key: _userIdKey, value: userId);
    if (nombre != null) await _storage.write(key: _nombreKey, value: nombre);
    if (apellido != null) {
      await _storage.write(key: _apellidoKey, value: apellido);
    }
    if (telefono != null) {
      await _storage.write(key: _telefonoKey, value: telefono);
    }
    if (fotoUrl != null && fotoUrl.isNotEmpty) {
      await _storage.write(key: _fotoKey, value: fotoUrl);
    } else {
      await _storage.delete(key: _fotoKey);
    }

    debugPrint(
      '[SESSION] Guardada para $email con rol $rol (userId: $userId)',
    );
  }

  // Obtener usuario completo
  static Future<Usuario?> obtenerUsuario() async {
    final email = await _storage.read(key: _emailKey);
    final token = await _storage.read(key: _tokenKey);
    final userId = await _storage.read(key: _userIdKey);

    if (email == null || token == null || token.isEmpty) return null;

    return Usuario(
      id: userId ?? '',
      email: email,
      nombre: await _storage.read(key: _nombreKey),
      apellido: await _storage.read(key: _apellidoKey),
      telefono: await _storage.read(key: _telefonoKey),
      fotoUrl: await _storage.read(key: _fotoKey),
      roles: [await _storage.read(key: _rolKey) ?? 'Cliente'],
    );
  }

  // Obtener token
  static Future<String?> obtenerToken() async {
    final token = await _storage.read(key: _tokenKey);
    debugPrint('[SESSION] Token recuperado: $token');
    return token;
  }

  // Obtener userId
  static Future<String?> obtenerUserId() async {
    final userId = await _storage.read(key: _userIdKey);
    debugPrint('[SESSION] UserId recuperado: $userId');
    return userId;
  }

  // Verificar sesión
  static Future<bool> haySesionActiva() async {
    final token = await _storage.read(key: _tokenKey);
    final email = await _storage.read(key: _emailKey);
    return token != null && token.isNotEmpty && email != null;
  }

  // Cerrar sesión completa
  static Future<void> cerrarSesion(BuildContext context) async {
    await _storage.deleteAll();
    await GoogleAuthServicio.cerrarSesionGoogle();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesion cerrada correctamente')),
      );
      context.go('/inicio_sesion');
    }
  }

  // Solo limpiar datos locales
  static Future<void> limpiarSesionLocal() async {
    await _storage.deleteAll();
    await GoogleAuthServicio.cerrarSesionGoogle();
  }
}
