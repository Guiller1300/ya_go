import 'dart:convert';
import 'package:http/http.dart' as http;
import '../modelos/otp_solicitud.dart';
import '../modelos/verificacion_otp.dart';

class ApiAutenticacion {
  static const String _baseUrl = 'http://192.168.0.19:5197/api/auth';

  /// 🔹 Login con Google
  static Future<Map<String, dynamic>?> loginConGoogle(String idToken) async {
    final url = Uri.parse('$_baseUrl/login/google');

    final respuesta = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'idToken': idToken}),
    );

    if (respuesta.statusCode == 200) {
      return jsonDecode(respuesta.body);
    } else {
      print('Error al iniciar sesión con Google: ${respuesta.body}');
      return null;
    }
  }

  /// 🔹 Enviar OTP al número
  static Future<bool> enviarOtp(OtpSolicitud solicitud) async {
    final url = Uri.parse('$_baseUrl/login/otp');

    final respuesta = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(solicitud.toJson()),
    );

    return respuesta.statusCode == 200;
  }

  /// 🔹 Verificar OTP
  static Future<Map<String, dynamic>?> verificarOtp(
    VerificacionOtpDto dto,
  ) async {
    final url = Uri.parse('$_baseUrl/login/otp/verificar');

    final respuesta = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(dto.toJson()),
    );

    if (respuesta.statusCode == 200) {
      return jsonDecode(respuesta.body);
    }

    return null;
  }
}
