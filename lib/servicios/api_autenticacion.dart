import 'dart:convert';
import 'package:http/http.dart' as http;
import '../modelos/login_respuesta.dart';
import '../configuracion/app_config.dart';

class ApiAutenticacion {
  static final String _baseUrl = '${AppConfig.apiBaseUrl}/auth';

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

  static Future<LoginRespuesta?> loginConEmailPassword(
    String email,
    String password,
  ) async {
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

  static Future<void> logout() async {
    final url = Uri.parse('$_baseUrl/logout');

    try {
      await http.post(url);
      print('[INFO] Sesión cerrada en servidor');
    } catch (e) {
      print('[EXCEPCIÓN] Error al cerrar sesión: $e');
    }
  }

  static Future<String?> subirFotoPerfil(
    String usuarioId,
    String imagePath,
  ) async {
    final url = Uri.parse('${AppConfig.apiBaseUrl}/UsuariosApi/subir-foto');

    try {
      var request = http.MultipartRequest('POST', url);
      request.fields['usuarioId'] = usuarioId;
      request.files.add(
        await http.MultipartFile.fromPath('archivo', imagePath),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('[OK] Foto subida correctamente: ${data['fotoUrl']}');
        return data['fotoUrl'];
      } else {
        print('[ERROR] Error al subir foto. Status: ${response.statusCode}');
        print('[ERROR] Body: ${response.body}');
        return null;
      }
    } catch (e) {
      print('[EXCEPCIÓN] Error en subirFotoPerfil: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> obtenerEstadisticasConductor(
    String usuarioId,
  ) async {
    final url = Uri.parse(
      '${AppConfig.apiBaseUrl}/UsuariosApi/estadisticas/$usuarioId',
    );

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        print('[ERROR] Error al obtener estadísticas: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('[EXCEPCIÓN] Error en obtenerEstadisticasConductor: $e');
      return null;
    }
  }
}
