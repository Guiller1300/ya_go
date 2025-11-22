import 'dart:convert';
import 'package:http/http.dart' as http;
import '../modelos/viaje_model.dart';
import 'sesion_servicio.dart';
import '../configuracion/app_config.dart';

class ApiConductor {
  // 🔹 Base URL centralizada
  static final String _baseUrl = '${AppConfig.apiBaseUrl}/viajes';

  // ============================================
  // 🚗 OBTENER VIAJES PENDIENTES
  // ============================================
  static Future<List<Viaje>> obtenerViajesPendientes() async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/pendientes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((e) => Viaje.fromJson(e)).toList();
      }

      if (response.statusCode == 401) {
        return [];
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  // ============================================
  // ✅ ACEPTAR VIAJE
  // ============================================
  static Future<Map<String, dynamic>> aceptarViaje(int idViaje) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/aceptar/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'exito': true,
          'mensaje': data['mensaje'] ?? 'Viaje aceptado correctamente',
        };
      }

      return {
        'exito': false,
        'mensaje': data['mensaje'] ?? 'Error al aceptar viaje',
      };
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }

  // ============================================
  // 🚦 INICIAR VIAJE (Conductor llegó al origen)
  // ============================================
  static Future<Map<String, dynamic>> iniciarViaje(int idViaje) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/iniciar/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'exito': true,
          'mensaje': data['mensaje'] ?? 'Viaje iniciado correctamente',
        };
      }

      return {
        'exito': false,
        'mensaje': data['mensaje'] ?? 'Error al iniciar viaje',
      };
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }

  // ============================================
  // 🏁 FINALIZAR VIAJE
  // ============================================
  static Future<Map<String, dynamic>> finalizarViaje(int idViaje) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/finalizar/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'exito': true,
          'mensaje': data['mensaje'] ?? 'Viaje finalizado correctamente',
        };
      }

      return {
        'exito': false,
        'mensaje': data['mensaje'] ?? 'Error al finalizar viaje',
      };
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }

  // ============================================
  // 🚕 REPORTAR UBICACIÓN EN TIEMPO REAL
  // ============================================
  static Future<bool> actualizarUbicacion(
    int idViaje,
    double latitud,
    double longitud,
  ) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return false;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/ubicacion/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'latitud': latitud, 'longitud': longitud}),
      );

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ============================================
  // 📊 ESTADÍSTICAS DEL CONDUCTOR (HOY)
  // ============================================
  static Future<Map<String, dynamic>> obtenerEstadisticasHoy() async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {
          'exito': false,
          'viajesCompletadosHoy': 0,
          'gananciasHoy': 0.0,
        };
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/estadisticas-conductor'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'exito': true,
          'viajesCompletadosHoy': data['viajesCompletadosHoy'] ?? 0,
          'gananciasHoy': (data['gananciasHoy'] ?? 0).toDouble(),
        };
      }

      return {
        'exito': false,
        'viajesCompletadosHoy': 0,
        'gananciasHoy': 0.0,
      };
    } catch (e) {
      return {
        'exito': false,
        'viajesCompletadosHoy': 0,
        'gananciasHoy': 0.0,
      };
    }
  }

  // ============================================
  // 🔄 OBTENER VIAJE ACTUAL (RECUPERACIÓN)
  // ============================================
  static Future<Map<String, dynamic>> obtenerViajeActual() async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/viaje-actual'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      }

      return {'exito': false, 'mensaje': 'Error al obtener viaje actual'};
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }
}
