import 'dart:convert';
import 'package:http/http.dart' as http;

import '../modelos/login_solicitud.dart';
import '../modelos/login_respuesta.dart';
import '../modelos/registro_solicitud.dart';
import '../modelos/registro_respuesta.dart';

class ApiAutenticacion {
  static const String _baseUrl = 'http://192.168.0.19:5197/api/auth';

  /// Iniciar sesión: envía las credenciales al backend y obtiene token y datos del usuario.
  static Future<LoginRespuesta?> iniciarSesion(LoginSolicitud solicitud) async {
    final url = Uri.parse('$_baseUrl/login');

    try {
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(solicitud.toJson()),
      );

      if (respuesta.statusCode == 200) {
        final data = jsonDecode(respuesta.body);
        return LoginRespuesta.fromJson(data);
      } else {
        print('Error en login: ${respuesta.statusCode} - ${respuesta.body}');
        return null;
      }
    } catch (e) {
      print('Excepción al intentar iniciar sesión: $e');
      return null;
    }
  }

  /// Registrar usuario: envía los datos del nuevo usuario al backend para su creación.
  static Future<RegistroRespuesta> registrarUsuario(
    RegistroSolicitud solicitud,
  ) async {
    final url = Uri.parse('$_baseUrl/registrar');

    try {
      final respuesta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(solicitud.toJson()),
      );

      if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
        return RegistroRespuesta.fromJson(jsonDecode(respuesta.body));
      } else {
        throw Exception('Error al registrar: ${respuesta.body}');
      }
    } catch (e) {
      throw Exception('Excepción al registrar usuario: $e');
    }
  }
}
