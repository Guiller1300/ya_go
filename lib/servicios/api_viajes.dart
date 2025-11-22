import 'dart:convert';
import 'package:http/http.dart' as http;
import '../modelos/viaje_model.dart';
import '../modelos/calificacion_model.dart';
import 'sesion_servicio.dart';
import 'package:flutter/material.dart';
import '../configuracion/app_config.dart';

class ApiViajes {
  // 🔹 Dirección base del backend
  //static const String _baseUrl = 'http://192.168.0.12:5197/api/viajes';
  static final String _baseUrl = '${AppConfig.apiBaseUrl}/viajes';

  // ============================================
  // 🔄 VERIFICAR ESTADO DE VIAJE (POLLING)
  // ============================================
  static Future<Map<String, dynamic>> verificarEstadoViaje(int idViaje) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/estado/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'exito': true,
          'estado': data['estado'],
          'conductor': data['conductor'],
          'fechaSolicitud': data['fechaSolicitud'],
        };
      }

      return {'exito': false, 'mensaje': 'Error al verificar estado'};
    } catch (e) {
      debugPrint('❌ Error verificando estado: $e');
      return {'exito': false, 'mensaje': 'Error de conexión: $e'};
    }
  }

  // ============================================
  // 🚕 OBTENER UBICACIÓN DEL CONDUCTOR
  // ============================================
  static Future<Map<String, dynamic>?> obtenerUbicacionConductor(
    int idViaje,
  ) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return null;
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/ubicacion/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final latKey = data.containsKey('latitud') ? 'latitud' : 'Latitud';
        final lngKey = data.containsKey('longitud') ? 'longitud' : 'Longitud';
        final timeKey = data.containsKey('actualizado')
            ? 'actualizado'
            : 'Actualizado';

        return {
          'latitud': (data[latKey] as num).toDouble(),
          'longitud': (data[lngKey] as num).toDouble(),
          'actualizado': data[timeKey],
        };
      }
    } catch (e) {
      debugPrint('Error obteniendo ubicación del conductor: $e');
    }
    return null;
  }

  // ============================================
  // 🚗 1️⃣ SOLICITAR VIAJE
  // ============================================
  static Future<Map<String, dynamic>> solicitarViaje(Viaje viaje) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final body = {
        'OrigenLat': viaje.origenLat,
        'OrigenLng': viaje.origenLng,
        'DestinoLat': viaje.destinoLat,
        'DestinoLng': viaje.destinoLng,
        'DistanciaKm': viaje.distanciaKm,
        'DuracionMin': viaje.duracionMin,
        'Costo': viaje.costo,
      };

      debugPrint('🚀 Solicitando viaje con token: $token');
      debugPrint('📦 Datos enviados: $body');

      final response = await http.post(
        Uri.parse('$_baseUrl/solicitar'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      print('🔹 Código HTTP: ${response.statusCode}');
      print('🔹 Cuerpo recibido: "${response.body}"');

      // Manejo de redirección (302)
      if (response.statusCode == 302 || response.statusCode == 301) {
        return {
          'exito': false,
          'mensaje': 'Error de autenticación. Tu token puede haber expirado.',
        };
      }

      // Si el body está vacío, retornar error
      if (response.body.isEmpty) {
        return {
          'exito': false,
          'mensaje': 'El servidor no respondió correctamente (respuesta vacía)',
        };
      }

      final data = jsonDecode(response.body);
      debugPrint('📨 Respuesta del servidor: $data');

      if (response.statusCode == 200) {
        return {
          'exito': true,
          'mensaje': data['mensaje'] ?? 'Viaje solicitado correctamente',
          'idViaje': data['idViaje'] ?? 0,
        };
      }

      if (response.statusCode == 401) {
        return {'exito': false, 'mensaje': 'Sesión expirada. Inicia sesión.'};
      }

      return {
        'exito': false,
        'mensaje': data['mensaje'] ?? 'Error al solicitar viaje',
      };
    } catch (e) {
      debugPrint('❌ Error solicitando viaje: $e');
      return {'exito': false, 'mensaje': 'Error de conexión: $e'};
    }
  }

  // ============================================
  // 🏁 2️⃣ FINALIZAR VIAJE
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

      if (response.statusCode == 400) {
        return {
          'exito': false,
          'mensaje': data['mensaje'] ?? 'El viaje no puede finalizarse aún',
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
  // ❌ 2️⃣ Cancelar viaje (pasajero)
  // ============================================
  static Future<Map<String, dynamic>> cancelarViaje(int idViaje) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/cancelar/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        return {
          'exito': true,
          'mensaje': data['mensaje'] ?? 'Viaje cancelado correctamente',
        };
      }

      if (response.statusCode == 400) {
        return {
          'exito': false,
          'mensaje': data['mensaje'] ?? 'El viaje no puede cancelarse',
        };
      }

      if (response.statusCode == 404) {
        return {'exito': false, 'mensaje': 'Viaje no encontrado'};
      }

      if (response.statusCode == 401) {
        return {'exito': false, 'mensaje': 'Sesión expirada. Inicia sesión.'};
      }

      return {
        'exito': false,
        'mensaje': data['mensaje'] ?? 'Error al cancelar viaje',
      };
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }

  // ============================================
  // ❌ 2.2️⃣ Cancelar viaje (CONDUCTOR)
  // ============================================
  static Future<Map<String, dynamic>> cancelarViajeConductor(int idViaje) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/cancelar-conductor/$idViaje'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        return {
          'exito': true,
          'mensaje': data['mensaje'] ?? 'Viaje cancelado correctamente',
        };
      }

      if (response.statusCode == 400) {
        return {
          'exito': false,
          'mensaje': data['mensaje'] ?? 'El viaje no puede cancelarse',
        };
      }

      if (response.statusCode == 404) {
        return {'exito': false, 'mensaje': 'Viaje no encontrado'};
      }

      if (response.statusCode == 401) {
        return {'exito': false, 'mensaje': 'Sesión expirada. Inicia sesión.'};
      }

      return {
        'exito': false,
        'mensaje': data['mensaje'] ?? 'Error al cancelar viaje',
      };
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }

  // ============================================
  // 🌟 3️⃣ CALIFICAR VIAJE
  // ============================================
  static Future<Map<String, dynamic>> calificarViaje(
    Calificacion calificacion,
  ) async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        return {'exito': false, 'mensaje': 'Usuario no autenticado'};
      }

      final body = {
        'IdViaje': calificacion.idViaje,
        'Puntuacion': calificacion.puntuacion,
        'Comentario': calificacion.comentario ?? '',
      };

      debugPrint('🌟 Enviando calificación: $body');

      final response = await http.post(
        Uri.parse('$_baseUrl/calificar'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      debugPrint('📨 Response status: ${response.statusCode}');
      debugPrint('📨 Response body: ${response.body}');

      // Si el body está vacío, manejar el error
      if (response.body.isEmpty) {
        return {
          'exito': false,
          'mensaje': 'El servidor no respondió correctamente (respuesta vacía)',
        };
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'exito': true,
          'mensaje': data['mensaje'] ?? 'Calificación enviada',
        };
      }

      if (response.statusCode == 400) {
        return {
          'exito': false,
          'mensaje': data['mensaje'] ?? 'Datos de calificación inválidos',
        };
      }

      if (response.statusCode == 404) {
        return {'exito': false, 'mensaje': 'Viaje no encontrado'};
      }

      if (response.statusCode == 401) {
        return {'exito': false, 'mensaje': 'Sesión expirada. Inicia sesión.'};
      }

      return {
        'exito': false,
        'mensaje': data['mensaje'] ?? 'Error al calificar viaje',
      };
    } catch (e) {
      debugPrint('❌ Error al calificar viaje: $e');
      return {'exito': false, 'mensaje': 'Error de conexión: $e'};
    }
  }

  // ============================================
  // 📋 4️⃣ OBTENER MIS VIAJES
  // ============================================

  // ============================================
  // 🔄 OBTENER VIAJE ACTIVO (Pendiente, Aceptado o EnCurso)
  // ============================================
  static Future<Viaje?> obtenerViajeActivo() async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        debugPrint('⚠️ No hay token disponible para obtener viaje activo.');
        return null;
      }

      final viajes = await obtenerMisViajes();

      // Buscar el viaje más reciente que esté en estado activo
      final viajeActivo = viajes.where((v) =>
        v.estado == 'Pendiente' ||
        v.estado == 'Aceptado' ||
        v.estado == 'EnCurso'
      ).isNotEmpty
        ? viajes.firstWhere((v) =>
            v.estado == 'Pendiente' ||
            v.estado == 'Aceptado' ||
            v.estado == 'EnCurso'
          )
        : null;

      if (viajeActivo != null) {
        debugPrint('🚗 Viaje activo encontrado: ID ${viajeActivo.idViaje}, Estado: ${viajeActivo.estado}');
      } else {
        debugPrint('✅ No hay viajes activos en curso.');
      }

      return viajeActivo;
    } catch (e) {
      debugPrint('❌ Error obteniendo viaje activo: $e');
      return null;
    }
  }

  // ============================================
  // 📋 4️⃣ OBTENER MIS VIAJES
  // ============================================
  static Future<List<Viaje>> obtenerMisViajes() async {
    try {
      final token = await SesionServicio.obtenerToken();
      if (token == null || token.isEmpty) {
        debugPrint('⚠️ No hay token disponible. Usuario debe iniciar sesión.');
        return [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/mis-viajes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        debugPrint('📦 Viajes raw: ${response.body}');
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((e) => Viaje.fromJson(e)).toList();
      }

      if (response.statusCode == 401) {
        debugPrint(
          '⚠️ Token expirado o inválido. El usuario debe volver a iniciar sesión.',
        );
        // En producción, aquí podrías limpiar la sesión y redirigir al login
        return [];
      }

      debugPrint(
        '⚠️ Error al obtener viajes: ${response.statusCode} - ${response.body}',
      );
      return [];
    } catch (e) {
      debugPrint('❌ Error en obtenerMisViajes: $e');
      return [];
    }
  }
}
