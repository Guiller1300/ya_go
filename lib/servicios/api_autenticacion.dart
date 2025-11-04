import 'dart:convert';
import 'package:http/http.dart' as http;
import '../modelos/login_respuesta.dart';

class ApiAutenticacion {
  static const String _baseUrl = 'http://192.168.0.12:5197/api/auth';

  // ================================
  // 1️⃣ Enviar OTP por correo
  // ================================
  static Future<bool> enviarOtpPorCorreo(String correo, String telefono) async {
    final url = Uri.parse('$_baseUrl/enviar-otp-correo');
    final respuesta = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'correo': correo, 'telefono': telefono}),
    );

    if (respuesta.statusCode == 200) {
      print('[OK] Código enviado a $correo');
      return true;
    } else {
      print('[ERROR] No se pudo enviar el código: ${respuesta.body}');
      return false;
    }
  }

  // ================================
  // 2️⃣ Verificar código OTP
  // ================================
  static Future<LoginRespuesta?> verificarOtp(
    String correo,
    String telefono,
    String codigo,
  ) async {
    final url = Uri.parse('$_baseUrl/verificar-otp');
    final respuesta = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'correo': correo,
        'telefono': telefono,
        'codigo': codigo,
      }),
    );

    if (respuesta.statusCode == 200) {
      final data = jsonDecode(respuesta.body);
      print('[OK] Sesión iniciada correctamente');
      return LoginRespuesta.fromJson(data);
    } else {
      print('[ERROR] Código inválido o expirado: ${respuesta.body}');
      return null;
    }
  }

  // ================================
  // 3️⃣ Login con Google
  // ================================
  static Future<LoginRespuesta?> loginConGoogle(String idToken) async {
    final url = Uri.parse('$_baseUrl/login/google');
    final respuesta = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'idToken': idToken}),
    );

    if (respuesta.statusCode == 200) {
      final data = jsonDecode(respuesta.body);
      print('[OK] Login con Google exitoso');
      return LoginRespuesta.fromJson(data);
    } else {
      print('[ERROR] Falló el login con Google: ${respuesta.body}');
      return null;
    }
  }

  // ================================
  // 4️⃣ Logout
  // ================================
  static Future<void> logout() async {
    final url = Uri.parse('$_baseUrl/logout');
    await http.post(url);
    print('[INFO] Sesión cerrada en servidor');
  }
}
