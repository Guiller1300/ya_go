import 'dart:convert';
import 'package:http/http.dart' as http;
import '../modelos/login_respuesta.dart';
import '../configuracion/app_config.dart';

class ApiAutenticacion {
  // 🔹 Base URL centralizada
  //  static const String _baseUrl = 'http://192.168.0.12:5197/api/auth';
  static final String _baseUrl = '${AppConfig.apiBaseUrl}/auth';

  // ================================
  // 1️⃣ Enviar OTP por correo
  // ================================
  static Future<bool> enviarOtpPorCorreo(String correo, String telefono) async {
    final url = Uri.parse('$_baseUrl/enviar-otp-correo');
    final body = {'correo': correo, 'telefono': telefono};

    try {
      final r = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (r.statusCode == 200) {
        print('[OK] Código enviado a $correo');
        return true;
      } else {
        print('[ERROR] No se pudo enviar el código: ${r.body}');
        return false;
      }
    } catch (e) {
      print('[EXCEPCIÓN] Error en enviarOtpPorCorreo: $e');
      return false;
    }
  }

  // ================================
  // 2️⃣ Verificar código OTP
  // ================================
  static Future<LoginRespuesta?> verificarOtp(
    String correo,
    String telefono,
    String codigo, {
    String? nombre,
    String? apellido,
  }) async {
    final url = Uri.parse('$_baseUrl/verificar-otp');
    final body = {
      'correo': correo,
      'telefono': telefono,
      'codigo': codigo,
      if (nombre != null && nombre.isNotEmpty) 'nombre': nombre,
      if (apellido != null && apellido.isNotEmpty) 'apellido': apellido,
    };

    try {
      final r = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        print('[OK] Sesión iniciada correctamente');
        return LoginRespuesta.fromJson(data);
      } else {
        print('[ERROR] Código inválido o expirado: ${r.body}');
        return null;
      }
    } catch (e) {
      print('[EXCEPCIÓN] Error en verificarOtp: $e');
      return null;
    }
  }

  // ================================
  // 3️⃣ Login con Google
  // ================================
  static Future<LoginRespuesta?> loginConGoogle(String idToken) async {
    final url = Uri.parse('$_baseUrl/login/google');
    final body = {'idToken': idToken};

    try {
      final r = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        print('[OK] Login con Google exitoso');
        return LoginRespuesta.fromJson(data);
      } else {
        print('[ERROR] Falló el login con Google: ${r.body}');
        return null;
      }
    } catch (e) {
      print('[EXCEPCIÓN] Error en loginConGoogle: $e');
      return null;
    }
  }

  // ================================
  // 4️⃣ Actualizar teléfono
  // ================================
  static Future<bool> actualizarTelefono(String email, String telefono) async {
    final url = Uri.parse('$_baseUrl/actualizar-telefono');
    final body = {'email': email, 'telefono': telefono};

    try {
      final r = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (r.statusCode == 200) {
        print('[OK] Teléfono actualizado correctamente');
        return true;
      } else {
        print('[ERROR] No se pudo actualizar el teléfono: ${r.body}');
        return false;
      }
    } catch (e) {
      print('[EXCEPCIÓN] Error en actualizarTelefono: $e');
      return false;
    }
  }

  // ================================
  // 5️⃣ Login con email y contraseña (para conductores)
  // ================================
  static Future<LoginRespuesta?> loginConEmailPassword(
      String email, String password) async {
    final url = Uri.parse('$_baseUrl/login');
    final body = {'email': email, 'password': password};

    try {
      final r = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        print('[OK] Login exitoso');
        return LoginRespuesta.fromJson(data);
      } else {
        print('[ERROR] Credenciales inválidas: ${r.body}');
        return null;
      }
    } catch (e) {
      print('[EXCEPCIÓN] Error en loginConEmailPassword: $e');
      return null;
    }
  }

  // ================================
  // 6️⃣ Logout
  // ================================
  static Future<void> logout() async {
    final url = Uri.parse('$_baseUrl/logout');

    try {
      await http.post(url);
      print('[INFO] Sesión cerrada en servidor');
    } catch (e) {
      print('[EXCEPCIÓN] Error al cerrar sesión: $e');
    }
  }
}
