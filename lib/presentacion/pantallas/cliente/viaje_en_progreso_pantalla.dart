import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;
import '../../../configuracion/app_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../proveedores/estado_viaje_proveedor.dart';
import '../../../servicios/api_viajes.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

class ViajeEnProgresoPantalla extends ConsumerStatefulWidget {
  final int idViaje;
  final double origenLat;
  final double origenLng;
  final double destinoLat;
  final double destinoLng;
  final double costo;

  const ViajeEnProgresoPantalla({
    super.key,
    required this.idViaje,
    required this.origenLat,
    required this.origenLng,
    required this.destinoLat,
    required this.destinoLng,
    required this.costo,
  });

  @override
  ConsumerState<ViajeEnProgresoPantalla> createState() =>
      _ViajeEnProgresoPantallaState();
}

class _ViajeEnProgresoPantallaState
    extends ConsumerState<ViajeEnProgresoPantalla> {
  final Completer<GoogleMapController> _mapController = Completer();
  Set<Marker> _marcadores = {};
  final Set<Polyline> _rutas = {};
  final PolylinePoints _polylinePoints = PolylinePoints();
  final String _apiKey = AppConfig.googleMapsApiKey;

  String _estado = 'Buscando conductor…';
  Timer? _pollingTimer;
  String? _conductorNombre;
  String? _conductorTelefono;
  String? _conductorFotoUrl;
  String? _conductorPlaca;
  String? _conductorModelo;
  String? _conductorColor;
  bool _conductorAsignado = false;
  BitmapDescriptor? _iconoMototaxi;
  LatLng? _ubicacionConductor;
  bool _centradoConductor = false;
  Timer? _ubicacionTimer;

  // 🕐 Cuenta regresiva
  Timer? _cuentaRegresivaTimer;
  int _segundosRestantes = 180; // 3 minutos = 180 segundos
  DateTime? _fechaSolicitudViaje;

  @override
  void initState() {
    super.initState();
    _cargarIconoConductor();
    _cargarRuta();
    _verificarEstadoInicial(); // 🔍 Verificar estado inicial del viaje (cargará el tiempo real)
    _iniciarPolling();
    // NO iniciar cuenta regresiva aquí - se iniciará después de obtener la fecha del servidor
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(estadoViajeProvider.notifier).ocultarOverlay();
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _ubicacionTimer?.cancel();
    _cuentaRegresivaTimer?.cancel();
    // No usar ref después de dispose, solo cancelar los timers
    super.dispose();
  }

  // 🕐 Iniciar cuenta regresiva de 10 minutos
  void _iniciarCuentaRegresiva() {
    _cuentaRegresivaTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _segundosRestantes--;
      });

      // Si llega a 0, expirar el viaje
      if (_segundosRestantes <= 0) {
        timer.cancel();
        _expirarViaje();
      }
    });
  }

  // ⏰ Expirar el viaje automáticamente
  Future<void> _expirarViaje() async {
    debugPrint('⏰ Viaje expirado por timeout de 3 minutos');

    _pollingTimer?.cancel();
    _ubicacionTimer?.cancel();
    _cuentaRegresivaTimer?.cancel();

    if (!mounted) return;

    ref.read(estadoViajeProvider.notifier).finalizar();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'El viaje ha expirado. No se encontró conductor disponible.',
        ),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 1500));

    if (mounted) {
      context.go('/inicio');
    }
  }

  // 🕐 Formatear tiempo restante (mm:ss)
  String _formatearTiempoRestante() {
    final minutos = _segundosRestantes ~/ 60;
    final segundos = _segundosRestantes % 60;
    return '${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}';
  }

  // 🔍 Verificar el estado inicial del viaje al cargar la pantalla
  Future<void> _verificarEstadoInicial() async {
    final resultado = await ApiViajes.verificarEstadoViaje(widget.idViaje);

    if (!mounted) return;

    if (resultado['exito'] == true) {
      final estado = resultado['estado'];
      final conductor = resultado['conductor'];
      final fechaSolicitudStr = resultado['fechaSolicitud'];

      debugPrint('🔍 Estado del viaje: $estado');
      debugPrint('🔍 FechaSolicitud recibida: $fechaSolicitudStr');

      // 🕐 Calcular tiempo restante real basado en FechaSolicitud del servidor
      if (fechaSolicitudStr != null) {
        try {
          // Parsear el DateTime - si termina en Z es UTC, si no, tratarlo como UTC también
          DateTime fechaSolicitud;
          if (fechaSolicitudStr.endsWith('Z')) {
            fechaSolicitud = DateTime.parse(fechaSolicitudStr);
          } else {
            // Si no tiene Z, asumimos que es UTC y lo parseamos como tal
            fechaSolicitud = DateTime.parse(fechaSolicitudStr + 'Z');
          }

          // Obtener la hora actual en UTC correctamente
          final ahora = DateTime.now().toUtc();
          final tiempoTranscurrido = ahora.difference(fechaSolicitud).inSeconds;
          final tiempoRestante =
              180 - tiempoTranscurrido; // 3 minutos = 180 segundos

          setState(() {
            _fechaSolicitudViaje = fechaSolicitud;
            _segundosRestantes = tiempoRestante > 0 ? tiempoRestante : 0;
          });

          debugPrint('⏰ FechaSolicitudStr recibida: $fechaSolicitudStr');
          debugPrint('⏰ FechaSolicitud parseada: $fechaSolicitud');
          debugPrint('⏰ DateTime.now(): ${DateTime.now()}');
          debugPrint('⏰ Ahora UTC: $ahora');
          debugPrint('⏰ Tiempo transcurrido: $tiempoTranscurrido segundos');
          debugPrint('⏰ Tiempo restante: $_segundosRestantes segundos');
        } catch (e) {
          debugPrint('⚠️ Error parseando FechaSolicitud: $e');
        }
      }

      // Iniciar cuenta regresiva si el viaje está pendiente
      if (estado == 'Pendiente') {
        debugPrint('⏰ Iniciando cuenta regresiva...');
        _iniciarCuentaRegresiva();
      }

      if (estado == 'Aceptado' || estado == 'EnCurso') {
        // El viaje ya tiene conductor asignado - DETENER CUENTA REGRESIVA
        _cuentaRegresivaTimer?.cancel();

        setState(() {
          _conductorAsignado = true;
          _conductorNombre =
              conductor?['nombre'] ?? conductor?['Nombre'] ?? 'Conductor';
          _conductorTelefono = (conductor?['telefono'] ??
                  conductor?['Telefono'] ??
                  conductor?['phoneNumber'] ??
                  conductor?['PhoneNumber'] ??
                  conductor?['telefonoConductor'] ??
                  conductor?['TelefonoConductor'])
              ?.toString()
              .trim();
          _conductorFotoUrl = conductor?['fotoUrl'] ?? conductor?['FotoUrl'];
          _conductorPlaca = conductor?['placa'] ?? conductor?['Placa'];
          _conductorModelo = conductor?['modelo'] ?? conductor?['Modelo'];
          _conductorColor = conductor?['color'] ?? conductor?['Color'];

          debugPrint(
            '🚕 Datos conductor: Nombre=$_conductorNombre, Tel=$_conductorTelefono, Placa=$_conductorPlaca',
          );

          if (estado == 'Aceptado') {
            _estado = 'Conductor en camino: $_conductorNombre';
          } else if (estado == 'EnCurso') {
            _estado = 'Viaje en curso';
          }
        });

        // Iniciar seguimiento de ubicación del conductor
        _iniciarSeguimientoUbicacionCliente();
        await _actualizarUbicacionConductorDesdeServidor();
      } else if (estado == 'Finalizado') {
        // 🏁 Si entramos y ya está finalizado, redirigir a calificación
        debugPrint('🏁 El viaje ya estaba finalizado al entrar.');
        ref.read(estadoViajeProvider.notifier).finalizar();

        if (mounted) {
          GoRouter.of(context).go(
            '/calificacion',
            extra: {
              'idViaje': widget.idViaje,
              'nombreConductor': conductor?['nombre'] ?? 'Conductor',
            },
          );
        }
      } else if (estado == 'Cancelado') {
        // ❌ Si entramos y está cancelado
        debugPrint('❌ El viaje estaba cancelado al entrar.');
        ref.read(estadoViajeProvider.notifier).finalizar();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Este viaje fue cancelado.')),
          );
          context.go('/inicio');
        }
      }
    }
  }

  void _iniciarPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final resultado = await ApiViajes.verificarEstadoViaje(widget.idViaje);

      if (resultado['exito'] == true && mounted) {
        final estado = resultado['estado'];

        if (estado == 'Expirado') {
          timer.cancel();
          _pollingTimer = null;
          _ubicacionTimer?.cancel();

          if (mounted) {
            try {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'El viaje ha expirado. No se encontro conductor disponible.',
                  ),
                  backgroundColor: Colors.orange,
                  duration: Duration(seconds: 4),
                ),
              );
            } catch (e) {
              debugPrint('Error showing expired SnackBar: $e');
            }

            await Future.delayed(const Duration(milliseconds: 1500));
            if (mounted) {
              ref.read(estadoViajeProvider.notifier).finalizar();
              context.go('/inicio');
            }
          }
        } else if (estado == 'Aceptado' && !_conductorAsignado) {
          // NO cancelar el timer aquí - necesitamos seguir haciendo polling
          // para detectar "EnCurso" y "Finalizado"
          // PERO SÍ detener la cuenta regresiva
          _cuentaRegresivaTimer?.cancel();

          final conductor = resultado['conductor'];
          setState(() {
            _conductorAsignado = true;
            _conductorNombre =
                conductor?['nombre'] ?? conductor?['Nombre'] ?? 'Conductor';
            _conductorTelefono =
                conductor?['telefono'] ?? conductor?['Telefono'];
            _conductorFotoUrl = conductor?['fotoUrl'] ?? conductor?['FotoUrl'];
            _conductorPlaca = conductor?['placa'] ?? conductor?['Placa'];
            _conductorModelo = conductor?['modelo'] ?? conductor?['Modelo'];
            _conductorColor = conductor?['color'] ?? conductor?['Color'];
            _estado = 'Conductor en camino: $_conductorNombre';

            debugPrint(
              '🚕 Polling conductor: Placa=$_conductorPlaca, Modelo=$_conductorModelo',
            );
          });

          _iniciarSeguimientoUbicacionCliente();
          await _actualizarUbicacionConductorDesdeServidor();

          if (mounted) {
            try {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$_conductorNombre acepto tu viaje'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 3),
                ),
              );
            } catch (e) {
              debugPrint('Error showing accepted SnackBar: $e');
            }
          }
        } else if (estado == 'Pendiente' && _conductorAsignado) {
          // 🚨 El conductor canceló, pero el viaje vuelve a estar disponible
          debugPrint('🚨 Conductor canceló - viaje vuelve a estar disponible');

          // Detener seguimiento de ubicación del conductor anterior
          _ubicacionTimer?.cancel();

          setState(() {
            _conductorAsignado = false;
            _conductorNombre = null;
            _conductorTelefono = null;
            _conductorFotoUrl = null;
            _ubicacionConductor = null;
            _centradoConductor = false;
            _estado = 'Buscando conductor…';
            // Reiniciar contador a 3 minutos
            _segundosRestantes = 180;
            // Quitar marcador del conductor
            _marcadores = _marcadores
                .where((m) => m.markerId != const MarkerId('conductor_live'))
                .toSet();
          });

          // Reiniciar cuenta regresiva
          _cuentaRegresivaTimer?.cancel();
          _iniciarCuentaRegresiva();

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'El conductor canceló. Buscando otro conductor...',
                ),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 3),
              ),
            );
          }
        } else if (estado == 'EnCurso' && _estado != 'Viaje en curso') {
          // Conductor inició el viaje (llegó al origen y comenzó el trayecto)
          setState(() {
            _estado = 'Viaje en curso';
          });

          if (mounted) {
            try {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('¡El conductor comenzó el viaje! 🚀'),
                  backgroundColor: Colors.blue,
                  duration: Duration(seconds: 3),
                ),
              );
            } catch (e) {
              debugPrint('Error showing in progress SnackBar: $e');
            }
          }
        } else if (estado == 'Finalizado') {
          timer.cancel();
          _pollingTimer = null;
          _ubicacionTimer?.cancel();

          if (mounted) {
            ref.read(estadoViajeProvider.notifier).finalizar();

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('¡Viaje finalizado! Gracias por usar YA!GO'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );

            await Future.delayed(const Duration(milliseconds: 1000));

            if (mounted) {
              GoRouter.of(context).go(
                '/calificacion',
                extra: {
                  'idViaje': widget.idViaje,
                  'nombreConductor': _conductorNombre ?? 'Conductor',
                },
              );
            }
          }
        } else if (estado == 'Cancelado') {
          timer.cancel();
          _pollingTimer = null;
          _ubicacionTimer?.cancel();

          if (mounted) {
            ref.read(estadoViajeProvider.notifier).finalizar();

            try {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('El viaje fue cancelado.'),
                  backgroundColor: Colors.orange,
                  duration: Duration(seconds: 2),
                ),
              );
            } catch (e) {
              debugPrint('Error showing cancelled SnackBar: $e');
            }

            await Future.delayed(const Duration(milliseconds: 800));

            if (mounted) {
              context.go('/inicio');
            }
          }
        }
      } else if (mounted) {
        debugPrint('⚠️ Error polling estado: ${resultado['mensaje']}');
      }
    });
  }

  Future<void> _cargarRuta() async {
    final origen = LatLng(widget.origenLat, widget.origenLng);
    final destino = LatLng(widget.destinoLat, widget.destinoLng);

    setState(() {
      _marcadores
        ..add(
          Marker(
            markerId: const MarkerId('origen'),
            position: origen,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
          ),
        )
        ..add(
          Marker(
            markerId: const MarkerId('destino'),
            position: destino,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
          ),
        );
    });

    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json?origin=${origen.latitude},${origen.longitude}&destination=${destino.latitude},${destino.longitude}&mode=driving&key=$_apiKey',
    );
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['routes'] != null && data['routes'].isNotEmpty) {
        final puntos = data['routes'][0]['overview_polyline']['points'];
        final coords = _polylinePoints.decodePolyline(puntos);
        final polyline = Polyline(
          polylineId: const PolylineId('ruta'),
          color: Colors.redAccent,
          width: 5,
          points: coords.map((p) => LatLng(p.latitude, p.longitude)).toList(),
        );
        setState(() {
          _rutas
            ..clear()
            ..add(polyline);
        });
        final controller = await _mapController.future;
        double minLat = origen.latitude;
        double maxLat = origen.latitude;
        double minLng = origen.longitude;
        double maxLng = origen.longitude;
        for (var p in coords) {
          if (p.latitude < minLat) minLat = p.latitude;
          if (p.latitude > maxLat) maxLat = p.latitude;
          if (p.longitude < minLng) minLng = p.longitude;
          if (p.longitude > maxLng) maxLng = p.longitude;
        }
        final bounds = LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        );
        await controller.animateCamera(
          CameraUpdate.newLatLngBounds(bounds, 80),
        );
      }
    }
  }

  Future<void> _cargarIconoConductor() async {
    try {
      final icono = await _crearIconoMototaxi();
      if (mounted) {
        setState(() {
          _iconoMototaxi = icono;
          _actualizarMarcadorConductor();
        });
      } else {
        _iconoMototaxi = icono;
      }
    } catch (e) {
      debugPrint('No se pudo cargar el icono del conductor: $e');
    }
  }

  void _iniciarSeguimientoUbicacionCliente() {
    _ubicacionTimer?.cancel();
    _ubicacionTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _actualizarUbicacionConductorDesdeServidor();
    });
  }

  Future<void> _actualizarUbicacionConductorDesdeServidor() async {
    final data = await ApiViajes.obtenerUbicacionConductor(widget.idViaje);
    if (data == null || !mounted) return;

    final nueva = LatLng(
      (data['latitud'] as num).toDouble(),
      (data['longitud'] as num).toDouble(),
    );

    setState(() {
      _ubicacionConductor = nueva;
      _actualizarMarcadorConductor();
    });

    if (!_centradoConductor && _mapController.isCompleted) {
      final controller = await _mapController.future;
      await controller.animateCamera(CameraUpdate.newLatLng(nueva));
      _centradoConductor = true;
    }
  }

  void _actualizarMarcadorConductor() {
    if (_ubicacionConductor == null) return;
    final updated = _marcadores
        .where((marker) => marker.markerId != const MarkerId('conductor_live'))
        .toSet();
    updated.add(
      Marker(
        markerId: const MarkerId('conductor_live'),
        position: _ubicacionConductor!,
        icon:
            _iconoMototaxi ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Tu conductor'),
        anchor: const Offset(0.5, 1),
      ),
    );
    _marcadores = updated;
  }

  // Formatear teléfono con código de país Nicaragua (+505)
  String _formatearTelefono(String telefono) {
    // Limpiar el teléfono de espacios y guiones
    String limpio = telefono.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Si ya tiene código de país, retornarlo
    if (limpio.startsWith('+')) return limpio;
    if (limpio.startsWith('505')) return '+$limpio';

    // Agregar código de Nicaragua
    return '+505$limpio';
  }

  Future<void> _llamarConductor() async {
    final telefono = _conductorTelefono?.trim();
    if (telefono == null || telefono.isEmpty) {
      if (mounted) {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se encontró número de teléfono del conductor'),
              backgroundColor: Colors.orange,
            ),
          );
        } catch (e) {
          debugPrint('Error showing no phone SnackBar: $e');
        }
      }
      return;
    }

    final telefonoFormateado = _formatearTelefono(telefono);
    final uri = Uri.parse('tel:$telefonoFormateado');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          try {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('No se puede llamar a: $telefonoFormateado'),
                backgroundColor: Colors.red,
              ),
            );
          } catch (e) {
            debugPrint('Error showing cannot call SnackBar: $e');
          }
        }
      }
    } catch (e) {
      if (mounted) {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al intentar llamar: $e'),
              backgroundColor: Colors.red,
            ),
          );
        } catch (e) {
          debugPrint('Error showing call error SnackBar: $e');
        }
      }
    }
  }

  // 🚫 Mostrar diálogo para cancelar el viaje
  void _mostrarDialogoCancelarViaje() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cancel_outlined,
                  size: 48,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 16),
                const Text(
                  '¿Cancelar viaje?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Si sales ahora, tu viaje será cancelado. ¿Estás seguro de que quieres cancelar?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext); // Cerrar diálogo

                      // Cancelar el viaje en el servidor
                      final resultado = await ApiViajes.cancelarViaje(
                        widget.idViaje,
                      );

                      if (resultado['exito'] == true) {
                        // Detener timers
                        _pollingTimer?.cancel();
                        _ubicacionTimer?.cancel();
                        _cuentaRegresivaTimer?.cancel();

                        // Limpiar estado
                        ref.read(estadoViajeProvider.notifier).finalizar();

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Viaje cancelado'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          context.go('/inicio');
                        }
                      } else {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                resultado['mensaje'] ??
                                    'No se pudo cancelar el viaje',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Sí, cancelar viaje',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext); // Solo cerrar diálogo
                  },
                  child: const Text(
                    'No, continuar',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.of(context).padding;

    return PopScope(
      canPop:
          false, // Evitar que el usuario pueda regresar con el botón de atrás
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // Mostrar diálogo de confirmación si intenta salir
        _mostrarDialogoCancelarViaje();
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: Stack(
          children: [
            Positioned.fill(
              child: GoogleMap(
                onMapCreated: (c) => _mapController.complete(c),
                initialCameraPosition: CameraPosition(
                  target: LatLng(widget.origenLat, widget.origenLng),
                  zoom: 14,
                ),
                markers: _marcadores,
                polylines: _rutas,
                zoomControlsEnabled: false,
                myLocationButtonEnabled: false,
                mapType: MapType.normal,
              ),
            ),
            Positioned(
              top: padding.top + 12,
              left: 16,
              right: 16,
              child: _buildTopBar(context),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: _buildBottomSheet(context, padding.bottom),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            // Mostrar diálogo de confirmación para cancelar viaje
            _mostrarDialogoCancelarViaje();
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.redAccent,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF1F2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.local_taxi,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Viaje en progreso',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        _estado,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE6E6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'C\$ ${widget.costo.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _verificarEstadoInicial,
                        child: const Icon(
                          Icons.refresh,
                          size: 16,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomSheet(BuildContext context, double bottomPadding) {
    final puedeCancelar = !_conductorAsignado;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 12, 24, bottomPadding + 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Status Badge & Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _conductorAsignado
                      ? Colors.green[50]
                      : Colors.orange[50],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _conductorAsignado
                            ? Colors.green
                            : Colors.orange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _conductorAsignado ? 'En camino' : 'Buscando...',
                      style: TextStyle(
                        color: _conductorAsignado
                            ? Colors.green[700]
                            : Colors.orange[700],
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Main Status Text
          Text(
            _estado,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.2,
            ),
          ),

          if (!_conductorAsignado) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.timer_outlined, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  'Expira en: ${_formatearTiempoRestante()}',
                  style: TextStyle(
                    fontSize: 14,
                    color: _segundosRestantes < 60
                        ? Colors.red
                        : Colors.grey[700],
                    fontWeight: _segundosRestantes < 60
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Unified Driver & Vehicle Card
          if (_conductorAsignado)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Driver Section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        // Avatar
                        GestureDetector(
                          onTap: () =>
                              _verFotoGrande(context, _conductorFotoUrl),
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.grey.shade100,
                                width: 2,
                              ),
                              image:
                                  _conductorFotoUrl != null &&
                                      _conductorFotoUrl!.isNotEmpty
                                  ? DecorationImage(
                                      image: NetworkImage(_conductorFotoUrl!),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                              color: Colors.grey.shade100,
                            ),
                            child:
                                _conductorFotoUrl == null ||
                                    _conductorFotoUrl!.isEmpty
                                ? Icon(
                                    Icons.person,
                                    color: Colors.grey.shade400,
                                    size: 30,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _conductorNombre ?? 'Conductor',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: Colors.amber[600],
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    '4.9', // Placeholder rating
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    '• Tu conductor',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Call Button
                        if (_conductorTelefono != null)
                          Material(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: _llamarConductor,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                child: Icon(
                                  Icons.phone_rounded,
                                  color: Colors.green.shade700,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Divider
                  Divider(height: 1, color: Colors.grey.shade100),

                  // Vehicle Section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.local_taxi_rounded,
                            color: Colors.blue.shade700,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_conductorModelo ?? 'Mototaxi'} • ${_conductorColor ?? 'Color no especificado'}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                child: Text(
                                  _conductorPlaca ?? 'Placa no registrada',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 24),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: puedeCancelar ? _cancelarViajeCliente : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    foregroundColor: Colors.black87,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    puedeCancelar ? 'Cancelar' : 'En camino',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: puedeCancelar
                          ? Colors.red.shade700
                          : Colors.grey.shade600,
                    ),
                  ),
                ),
              ),
              if (_conductorAsignado) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _mostrarCentroSeguridad,
                    icon: const Icon(Icons.shield_outlined, size: 22),
                    label: const Text(
                      'Seguridad',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(
                        0xFF2B2E4A,
                      ), // Modern Dark Blue
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _mostrarCentroSeguridad() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Centro de Seguridad',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),
            _buildSafetyOption(
              icon: Icons.share_location_rounded,
              title: 'Compartir mi viaje',
              subtitle: 'Enviar detalles del viaje a un contacto',
              color: Colors.blue,
              onTap: () {
                Navigator.pop(context);
                _compartirViaje();
              },
            ),
            const SizedBox(height: 16),
            _buildSafetyOption(
              icon: Icons.local_police_rounded,
              title: 'Llamar a la Policía (118)',
              subtitle: 'Emergencia policial en Nicaragua',
              color: Colors.red,
              onTap: () {
                Navigator.pop(context);
                _llamarPolicia();
              },
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  void _verFotoGrande(BuildContext context, String? url) {
    if (url == null || url.isEmpty) return;
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(color: Colors.black87),
              ),
            ),
            InteractiveViewer(
              panEnabled: true,
              minScale: 0.5,
              maxScale: 4,
              child: Image.network(url, fit: BoxFit.contain),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _compartirViaje() async {
    final conductor = _conductorNombre ?? 'Un conductor';
    final placa = _conductorPlaca ?? 'Placa desconocida';
    final modelo = _conductorModelo ?? 'Mototaxi';
    final telefono = _conductorTelefono ?? 'No disponible';

    final mensaje =
        '''
🚖 *Viaje en YA!GO*
Estoy en un viaje con $conductor.
🛺 Vehículo: $modelo
🔢 Placa: $placa
📞 Teléfono: $telefono
📍 Destino: C\$ ${widget.costo.toStringAsFixed(0)}
    
¡Sigue mi viaje!
''';

    await Share.share(mensaje);
  }

  Future<void> _llamarPolicia() async {
    final uri = Uri.parse('tel:118');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el marcador')),
        );
      }
    }
  }

  Future<void> _cancelarViajeCliente() async {
    // Usar el mismo diálogo estilizado
    _mostrarDialogoCancelarViaje();
  }

  Future<BitmapDescriptor> _crearIconoMototaxi() async {
    final byteData = await rootBundle.load('assets/icons/mototaxi.png');
    final codec = await ui.instantiateImageCodec(
      byteData.buffer.asUint8List(),
      targetWidth: 64,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(data!.buffer.asUint8List());
  }
}
