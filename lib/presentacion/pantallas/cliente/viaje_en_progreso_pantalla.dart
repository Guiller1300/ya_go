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
        content: Text('El viaje ha expirado. No se encontró conductor disponible.'),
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
          final tiempoRestante = 180 - tiempoTranscurrido; // 3 minutos = 180 segundos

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
          _conductorNombre = conductor?['nombre'] ?? 'Conductor';
          _conductorTelefono = conductor?['telefono'];
          _conductorFotoUrl = conductor?['fotoUrl'];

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
              Navigator.pop(context);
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
            _conductorNombre = conductor?['nombre'] ?? 'Conductor';
            _conductorTelefono = conductor?['telefono'];
            _conductorFotoUrl = conductor?['fotoUrl'];
            _estado = 'Conductor en camino: $_conductorNombre';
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
              Navigator.pop(context);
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

  Future<void> _llamarConductor() async {
    if (_conductorTelefono == null || _conductorTelefono!.isEmpty) {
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

    final uri = Uri.parse('tel:$_conductorTelefono');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (mounted) {
          try {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('No se puede llamar a: $_conductorTelefono'),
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
                      final resultado = await ApiViajes.cancelarViaje(widget.idViaje);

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
                              content: Text(resultado['mensaje'] ?? 'No se pudo cancelar el viaje'),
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
      canPop: false, // Evitar que el usuario pueda regresar con el botón de atrás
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
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      padding: EdgeInsets.fromLTRB(20, 18, 20, bottomPadding + 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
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
          const SizedBox(height: 16),
          Row(
            children: const [
              Icon(Icons.local_taxi_rounded, color: Colors.redAccent),
              SizedBox(width: 8),
              Text(
                'Estado del viaje',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4F4),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.15),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Icon(
                    _conductorAsignado ? Icons.check_circle : Icons.timelapse,
                    color: _conductorAsignado ? Colors.green : Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _estado,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      // Mostrar cuenta regresiva solo si NO hay conductor asignado
                      if (!_conductorAsignado) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.timer, size: 16, color: Colors.orange),
                            const SizedBox(width: 4),
                            Text(
                              'Expira en: ${_formatearTiempoRestante()}',
                              style: TextStyle(
                                fontSize: 13,
                                color: _segundosRestantes < 60
                                    ? Colors.red
                                    : Colors.black54,
                                fontWeight: _segundosRestantes < 60
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_conductorAsignado && _conductorTelefono != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  // Avatar del conductor con imagen o ícono por defecto
                  _conductorFotoUrl != null && _conductorFotoUrl!.isNotEmpty
                      ? Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.green, width: 2),
                            image: DecorationImage(
                              image: NetworkImage(_conductorFotoUrl!),
                              fit: BoxFit.cover,
                            ),
                          ),
                        )
                      : Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.green, width: 2),
                          ),
                          child: const Icon(
                            Icons.person,
                            color: Colors.green,
                            size: 28,
                          ),
                        ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tu conductor',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                        Text(
                          _conductorNombre ?? 'Conductor',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _llamarConductor(),
                    icon: const Icon(Icons.phone, color: Colors.green),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: puedeCancelar ? _cancelarViajeCliente : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: puedeCancelar
                        ? Colors.grey.shade200
                        : Colors.grey.shade100,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(
                    puedeCancelar ? 'Cancelar' : 'Esperando llegada',
                    style: TextStyle(
                      color: puedeCancelar ? Colors.black87 : Colors.black45,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.shield_rounded, color: Colors.white),
                  label: const Text(
                    'Seguridad',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
