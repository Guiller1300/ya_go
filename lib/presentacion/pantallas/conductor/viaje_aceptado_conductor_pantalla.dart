import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:geocoding/geocoding.dart';
import '../../../modelos/viaje_model.dart';
import '../../../servicios/api_conductor.dart';
import '../../../servicios/api_viajes.dart';
import '../../../configuracion/app_config.dart';

class ViajeAceptadoConductorPantalla extends StatefulWidget {
  final Viaje viaje;

  const ViajeAceptadoConductorPantalla({super.key, required this.viaje});

  @override
  State<ViajeAceptadoConductorPantalla> createState() =>
      _ViajeAceptadoConductorPantallaState();
}

class _ViajeAceptadoConductorPantallaState
    extends State<ViajeAceptadoConductorPantalla> {
  bool _cargando = false;
  bool _iniciandoViaje = false;

  // 📍 Map variables
  final Completer<GoogleMapController> _mapController = Completer();
  LatLng? _posicionConductor;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  bool _cargandoMapa = true;
  LatLngBounds? _cameraBounds;
  bool _cameraBoundsApplied = false;
  StreamSubscription<Position>? _ubicacionSubscription;

  // ⏱️ Timer
  int _tiempoTranscurrido = 0;
  Timer? _timer;

  // 📍 Dirección del punto de recogida
  String _direccionRecogida = 'Cargando dirección...';

  @override
  void initState() {
    super.initState();
    _inicializarMapa();
    _iniciarTimer();
    _obtenerDireccionRecogida();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ubicacionSubscription?.cancel();
    super.dispose();
  }

  void _iniciarTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _tiempoTranscurrido++);
      }
    });
  }

  String _formatearTiempo(int segundos) {
    final minutos = segundos ~/ 60;
    final segs = segundos % 60;
    return '${minutos.toString().padLeft(2, '0')}:${segs.toString().padLeft(2, '0')}';
  }

  Future<void> _obtenerDireccionRecogida() async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        widget.viaje.origenLat,
        widget.viaje.origenLng,
      );

      if (placemarks.isNotEmpty && mounted) {
        final place = placemarks.first;
        String direccion = '';

        // Construir la dirección con las partes disponibles
        if (place.street != null && place.street!.isNotEmpty) {
          direccion = place.street!;
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          if (direccion.isNotEmpty) direccion += ', ';
          direccion += place.subLocality!;
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          if (direccion.isNotEmpty) direccion += ', ';
          direccion += place.locality!;
        }

        // Si no hay información, mostrar al menos ciudad o país
        if (direccion.isEmpty) {
          direccion = place.locality ?? place.country ?? 'Dirección no disponible';
        }

        setState(() {
          _direccionRecogida = direccion;
        });
      }
    } catch (e) {
      debugPrint('Error obteniendo dirección: $e');
      if (mounted) {
        setState(() {
          _direccionRecogida = '${widget.viaje.origenLat.toStringAsFixed(4)}, ${widget.viaje.origenLng.toStringAsFixed(4)}';
        });
      }
    }
  }

  Future<void> _inicializarMapa() async {
    try {
      final posicion = await Geolocator.getCurrentPosition();
      _posicionConductor = LatLng(posicion.latitude, posicion.longitude);

      _actualizarMarkerConductor(_posicionConductor!);
      await _reportarUbicacionAlServidor(_posicionConductor!);

      _markers.add(
        Marker(
          markerId: const MarkerId('origen'),
          position: LatLng(widget.viaje.origenLat, widget.viaje.origenLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'Punto de recogida'),
        ),
      );

      _markers.add(
        Marker(
          markerId: const MarkerId('destino'),
          position: LatLng(widget.viaje.destinoLat, widget.viaje.destinoLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: 'Destino'),
        ),
      );

      await _obtenerRuta();

      final bounds = _calcularBounds([
        _posicionConductor!,
        LatLng(widget.viaje.origenLat, widget.viaje.origenLng),
        LatLng(widget.viaje.destinoLat, widget.viaje.destinoLng),
      ]);

      if (mounted) {
        setState(() {
          _cameraBounds = bounds;
          _cameraBoundsApplied = false;
          _cargandoMapa = false;
        });
      }

      _iniciarSeguimientoUbicacion();
    } catch (e) {
      debugPrint('Error inicializando mapa: $e');
      if (mounted) {
        setState(() => _cargandoMapa = false);
      }
    }
  }

  LatLngBounds _calcularBounds(List<LatLng> positions) {
    double minLat = positions.first.latitude;
    double maxLat = positions.first.latitude;
    double minLng = positions.first.longitude;
    double maxLng = positions.first.longitude;

    for (var pos in positions) {
      if (pos.latitude < minLat) minLat = pos.latitude;
      if (pos.latitude > maxLat) maxLat = pos.latitude;
      if (pos.longitude < minLng) minLng = pos.longitude;
      if (pos.longitude > maxLng) maxLng = pos.longitude;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  Future<void> _obtenerRuta() async {
    if (_posicionConductor == null) return;

    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${_posicionConductor!.latitude},${_posicionConductor!.longitude}&'
        'destination=${widget.viaje.origenLat},${widget.viaje.origenLng}&'
        'mode=driving&'
        'key=${AppConfig.googleMapsApiKey}',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final polylinePoints =
              data['routes'][0]['overview_polyline']['points'];
          final List<LatLng> puntos = _decodePolyline(polylinePoints);

          setState(() {
            _polylines.add(
              Polyline(
                polylineId: const PolylineId('ruta_a_origen'),
                points: puntos,
                color: Colors.blue,
                width: 5,
              ),
            );
          });
        }
      }
    } catch (e) {
      debugPrint('Error obteniendo ruta: $e');
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return points;
  }

  void _iniciarSeguimientoUbicacion() {
    _ubicacionSubscription?.cancel();
    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 8,
    );
    _ubicacionSubscription =
        Geolocator.getPositionStream(locationSettings: settings).listen((
          posicion,
        ) {
          final latLng = LatLng(posicion.latitude, posicion.longitude);
          _posicionConductor = latLng;
          if (mounted) {
            setState(() => _actualizarMarkerConductor(latLng));
          } else {
            _actualizarMarkerConductor(latLng);
          }
          unawaited(_reportarUbicacionAlServidor(latLng));
        });
  }

  Future<void> _reportarUbicacionAlServidor(LatLng posicion) async {
    final id = widget.viaje.idViaje;
    if (id == null) return;
    await ApiConductor.actualizarUbicacion(
      id,
      posicion.latitude,
      posicion.longitude,
    );
  }

  void _actualizarMarkerConductor(LatLng posicion) {
    _markers.removeWhere(
      (marker) => marker.markerId == const MarkerId('conductor'),
    );
    _markers.add(
      Marker(
        markerId: const MarkerId('conductor'),
        position: posicion,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Tu ubicaci��n'),
      ),
    );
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

  Future<void> _llamarCliente() async {
    final phoneNumber = widget.viaje.telefonoCliente?.trim();
    if (phoneNumber == null || phoneNumber.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se encontró número de teléfono del cliente'),
          ),
        );
      }
      return;
    }

    final telefonoFormateado = _formatearTelefono(phoneNumber);
    final url = Uri.parse('tel:$telefonoFormateado');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se puede llamar a: $telefonoFormateado')),
        );
      }
    }
  }

  Future<void> _abrirNavegacion() async {
    final lat = widget.viaje.origenLat;
    final lng = widget.viaje.origenLng;

    final List<Uri> opciones = [
      Uri.parse('google.navigation:q=$lat,$lng&mode=d'),
      Uri.parse('comgooglemaps://?daddr=$lat,$lng&directionsmode=driving'),
      Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
    ];

    for (final uri in opciones) {
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {
        // Ignorar y probar la siguiente opcion
      }
    }

    if (!mounted) return;
    await _mostrarAvisoInicioViaje(
      titulo: 'No se pudo abrir la navegacion',
      mensaje:
          'Instala Google Maps u otra app de navegacion para poder guiarte al punto de recogida.',
      icono: Icons.map_outlined,
      color: Colors.redAccent,
    );
  }

  Future<void> _iniciarViaje() async {
    if (widget.viaje.idViaje == null) return;

    setState(() => _iniciandoViaje = true);

    const double distanciaMinimaMetros = 80;
    try {
      final posicionActual = await Geolocator.getCurrentPosition();
      _posicionConductor = LatLng(
        posicionActual.latitude,
        posicionActual.longitude,
      );
      final distancia = Geolocator.distanceBetween(
        posicionActual.latitude,
        posicionActual.longitude,
        widget.viaje.origenLat,
        widget.viaje.origenLng,
      );

      if (distancia > distanciaMinimaMetros) {
        await _mostrarAvisoInicioViaje(
          titulo: 'Aun estás lejos',
          mensaje:
              'Necesitas estar más cerca del punto de recogida para iniciar el viaje.\n',
          icono: Icons.social_distance,
          color: Colors.orange,
        );
        setState(() => _iniciandoViaje = false);
        return;
      }
    } catch (e) {
      await _mostrarAvisoInicioViaje(
        titulo: 'No pudimos ubicarte',
        mensaje: 'Activa el GPS y vuelve a intentarlo.',
        icono: Icons.location_off,
        color: Colors.redAccent,
      );
      setState(() => _iniciandoViaje = false);
      return;
    }

    // Llamar al API para cambiar estado a "EnCurso"
    final resultado = await ApiConductor.iniciarViaje(widget.viaje.idViaje!);

    if (!mounted) return;

    if (resultado['exito'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Viaje iniciado! Dirígete al destino'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

      // Navegar a pantalla de viaje en progreso
      context.push('/conductor/viaje_en_progreso', extra: widget.viaje);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultado['mensaje'] ?? 'Error al iniciar viaje'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => _iniciandoViaje = false);
  }

  Future<void> _cancelarViaje() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar viaje?'),
        content: const Text(
          '¿Estás seguro de que quieres cancelar este viaje? El pasajero buscará otro conductor.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted && widget.viaje.idViaje != null) {
      setState(() => _cargando = true);

      final resultado = await ApiViajes.cancelarViajeConductor(
        widget.viaje.idViaje!,
      );

      if (mounted) {
        if (resultado['exito'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Viaje cancelado. El pasajero buscará otro conductor.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          context.go('/conductor/inicio');
        } else {
          setState(() => _cargando = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resultado['mensaje'] ?? 'Error al cancelar viaje'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: SafeArea(
        child: Column(
          children: [
            // ============================================
            // 📱 HEADER
            // ============================================
            _buildHeader(),

            // ============================================
            // 🗺️ MAP
            // ============================================
            Expanded(flex: 3, child: _buildMap()),

            // ============================================
            // 📋 TRIP INFO & ACTIONS
            // ============================================
            _buildBottomSheet(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final distancia =
        Geolocator.distanceBetween(
          _posicionConductor?.latitude ?? widget.viaje.origenLat,
          _posicionConductor?.longitude ?? widget.viaje.origenLng,
          widget.viaje.origenLat,
          widget.viaje.origenLng,
        ) /
        1000;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade700, Colors.green.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => context.go('/conductor/inicio'),
              ),
              const Expanded(
                child: Text(
                  'VIAJE ACEPTADO',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildHeaderStat(
                Icons.near_me,
                '${distancia.toStringAsFixed(1)} km',
                'Distancia',
              ),
              _buildHeaderStat(
                Icons.timer,
                _formatearTiempo(_tiempoTranscurrido),
                'Tiempo',
              ),
              _buildHeaderStat(
                Icons.attach_money,
                'C\$ ${widget.viaje.costo.toStringAsFixed(0)}',
                'Ganancia',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }

  Widget _buildMap() {
    if (_cargandoMapa) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: GoogleMap(
          onMapCreated: _onMapCreated,
          initialCameraPosition: CameraPosition(
            target:
                _posicionConductor ??
                LatLng(widget.viaje.origenLat, widget.viaje.origenLng),
            zoom: 14,
          ),
          markers: _markers,
          polylines: _polylines,
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          zoomControlsEnabled: false,
          compassEnabled: true,
          mapType: MapType.normal,
        ),
      ),
    );
  }

  Widget _buildBottomSheet() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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

          // Pickup Location Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on_rounded,
                  color: Colors.green.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Punto de recogida',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _direccionRecogida,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Passenger Card
          if (widget.viaje.nombrePasajero != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                children: [
                  // Avatar
                  GestureDetector(
                    onTap: () =>
                        _verFotoGrande(context, widget.viaje.fotoPasajero),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        image:
                            widget.viaje.fotoPasajero != null &&
                                widget.viaje.fotoPasajero!.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(widget.viaje.fotoPasajero!),
                                fit: BoxFit.cover,
                              )
                            : null,
                        color: Colors.blue.shade100,
                      ),
                      child:
                          widget.viaje.fotoPasajero == null ||
                              widget.viaje.fotoPasajero!.isEmpty
                          ? Icon(
                              Icons.person,
                              color: Colors.blue.shade700,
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
                          'Tu pasajero',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade900.withOpacity(0.6),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          widget.viaje.nombrePasajero ?? 'Pasajero',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: _llamarCliente,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        child: const Icon(
                          Icons.phone_rounded,
                          color: Colors.blue,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 24),

          // Navigation Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _abrirNavegacion,
              icon: const Icon(Icons.navigation_rounded, size: 20),
              label: const Text('Abrir en Google Maps'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.indigo,
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: Colors.indigo.shade100, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Start Trip Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _iniciandoViaje ? null : _iniciarViaje,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50), // Modern Green
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _iniciandoViaje
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Iniciar Viaje',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 12),

          // Cancel Button
          TextButton(
            onPressed: _cancelarViaje,
            style: TextButton.styleFrom(
              foregroundColor: Colors.red.shade400,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Cancelar viaje',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onMapCreated(GoogleMapController controller) async {
    if (!_mapController.isCompleted) {
      _mapController.complete(controller);
    }

    if (_cameraBounds != null && !_cameraBoundsApplied) {
      await Future.delayed(const Duration(milliseconds: 300));
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(_cameraBounds!, 80),
      );
      if (mounted) {
        setState(() => _cameraBoundsApplied = true);
      }
    }
  }

  Future<void> _mostrarAvisoInicioViaje({
    required String titulo,
    required String mensaje,
    required IconData icono,
    required Color color,
  }) async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icono, color: color, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                mensaje,
                style: const TextStyle(fontSize: 15, color: Colors.black87),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Entendido',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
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
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 30,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
