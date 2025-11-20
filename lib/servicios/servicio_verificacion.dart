import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class ServicioVerificacion {
  /// Verifica si hay conexión a internet (Mobile o WiFi)
  static Future<bool> verificarConectividad() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    return !connectivityResult.contains(ConnectivityResult.none);
  }

  /// Verifica si el GPS está encendido
  static Future<bool> verificarGPS() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Verifica si la aplicación tiene permisos de ubicación
  static Future<bool> verificarPermisos() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return false;
    }
    return true;
  }

  /// Verifica todos los requisitos y muestra diálogos si algo falla
  /// Retorna true si todo está OK
  static Future<bool> verificarRequisitos(BuildContext context) async {
    // 1. Verificar Conectividad
    final tieneInternet = await verificarConectividad();
    if (!tieneInternet) {
      if (context.mounted) {
        _mostrarDialogoError(
          context,
          'Sin conexión a Internet',
          'Por favor, verifica tu conexión WiFi o datos móviles para continuar.',
          Icons.wifi_off_rounded,
        );
      }
      return false;
    }

    // 2. Verificar GPS Encendido
    final gpsActivo = await verificarGPS();
    if (!gpsActivo) {
      if (context.mounted) {
        _mostrarDialogoAccion(
          context,
          'GPS Desactivado',
          'Es necesario activar el GPS para usar la aplicación.',
          Icons.location_off_rounded,
          'Activar GPS',
          () => Geolocator.openLocationSettings(),
        );
      }
      return false;
    }

    // 3. Verificar Permisos
    final tienePermisos = await verificarPermisos();
    if (!tienePermisos) {
      if (context.mounted) {
        _mostrarDialogoAccion(
          context,
          'Permisos requeridos',
          'Necesitamos acceso a tu ubicación para que el servicio funcione.',
          Icons.security_rounded,
          'Abrir Configuración',
          () => Geolocator.openAppSettings(),
        );
      }
      return false;
    }

    return true;
  }

  static void _mostrarDialogoError(
    BuildContext context,
    String titulo,
    String mensaje,
    IconData icono,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            Icon(icono, color: Colors.red),
            const SizedBox(width: 10),
            Expanded(child: Text(titulo)),
          ],
        ),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  static void _mostrarDialogoAccion(
    BuildContext context,
    String titulo,
    String mensaje,
    IconData icono,
    String textoBoton,
    VoidCallback accion,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            Icon(icono, color: Colors.orange),
            const SizedBox(width: 10),
            Expanded(child: Text(titulo)),
          ],
        ),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              accion();
            },
            child: Text(textoBoton),
          ),
        ],
      ),
    );
  }
}
