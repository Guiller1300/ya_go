import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../../servicios/api_conductor.dart';
import '../../../modelos/viaje_model.dart';
import '../../../configuracion/app_config.dart';

class ViajeEnProgresoConductorPantalla extends StatefulWidget {
  final Viaje viaje;

  const ViajeEnProgresoConductorPantalla({super.key, required this.viaje});

  @override
  State<ViajeEnProgresoConductorPantalla> createState() =>
      _ViajeEnProgresoConductorPantallaState();
}

class _ViajeEnProgresoConductorPantallaState
    extends State<ViajeEnProgresoConductorPantalla> {
  bool _finalizando = false;

  // 📍 Map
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
  double _distanciaRestante = 0.0;
  int _tiempoRestanteMin = 0;

  @override
  void initState() {
    super.initState();
    _inicializarMapa();
    _iniciarTimer();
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
        _actualizarDistanciaRestante();
      }
    });
  }

  void _actualizarDistanciaRestante() {
    if (_posicionConductor == null) return;

    final distancia = Geolocator.distanceBetween(
      _posicionConductor!.latitude,
      _posicionConductor!.longitude,
      widget.viaje.destinoLat,
      widget.viaje.destinoLng,
    ) / 1000;

    setState(() {
      _distanciaRestante = distancia;
      // Estimate time at 30 km/h average
      _tiempoRestanteMin = ((distancia / 30) * 60).ceil();
    });
  }

  String _formatearTiempo(int segundos) {
    final horas = segundos ~/ 3600;
    final minutos = (segundos % 3600) ~/ 60;
    final segs = segundos % 60;

    if (horas > 0) {
      return '${horas.toString().padLeft(2, '0')}:${minutos.toString().padLeft(2, '0')}:${segs.toString().padLeft(2, '0')}';
    }
    return '${minutos.toString().padLeft(2, '0')}:${segs.toString().padLeft(2, '0')}';
  }

  Future<void> _inicializarMapa() async {
    try {
      final posicion = await Geolocator.getCurrentPosition();
      _posicionConductor = LatLng(posicion.latitude, posicion.longitude);

      _actualizarMarkerConductor(_posicionConductor!);
      await _reportarUbicacionAlServidor(_posicionConductor!);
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
        LatLng(widget.viaje.destinoLat, widget.viaje.destinoLng),
      ]);

      _actualizarDistanciaRestante();

      if (mounted) {
        setState(() {
          _cameraBounds = bounds;
          _cameraBoundsApplied = false;
          _cargandoMapa = false;
        });
      }

      _iniciarSeguimientoUbicacion();
    } catch (e) {
      if (mounted) setState(() => _cargandoMapa = false);
    }
  }

  LatLngBounds _calcularBounds(List<LatLng> positions) {
    double minLat = positions.first.latitude, maxLat = positions.first.latitude;
    double minLng = positions.first.longitude, maxLng = positions.first.longitude;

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
        'destination=${widget.viaje.destinoLat},${widget.viaje.destinoLng}&'
        'mode=driving&'
        'key=${AppConfig.googleMapsApiKey}',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final polylinePoints = data['routes'][0]['overview_polyline']['points'];
          final List<LatLng> puntos = _decodePolyline(polylinePoints);

          setState(() {
            _polylines.add(
              Polyline(
                polylineId: const PolylineId('ruta_destino'),
                points: puntos,
                color: Colors.redAccent,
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
        Geolocator.getPositionStream(locationSettings: settings).listen(
      (posicion) {
        final latLng = LatLng(posicion.latitude, posicion.longitude);
        _posicionConductor = latLng;
        if (mounted) {
          setState(() {
            _actualizarMarkerConductor(latLng);
            _actualizarDistanciaRestante();
          });
        } else {
          _actualizarMarkerConductor(latLng);
        }
        unawaited(_reportarUbicacionAlServidor(latLng));
      },
    );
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
        icon: BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueAzure,
        ),
        infoWindow: const InfoWindow(title: 'Tu ubicaci��n'),
      ),
    );
  }

  Future<void> _finalizarViaje() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Finalizar viaje?'),
        content: const Text('¿Confirmás que el pasajero llegó a su destino?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Sí, finalizar'),
          ),
        ],
      ),
    );

    if (confirmar == true && widget.viaje.idViaje != null) {
      setState(() => _finalizando = true);

      final resultado = await ApiConductor.finalizarViaje(widget.viaje.idViaje!);

      if (mounted) {
        if (resultado['exito'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Viaje finalizado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          context.go('/conductor/inicio');
        } else {
          setState(() => _finalizando = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resultado['mensaje'] ?? 'Error al finalizar viaje'),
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
            _buildHeader(),
            Expanded(flex: 3, child: _buildMap()),
            _buildBottomSheet(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade500],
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
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.6),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'VIAJE EN PROGRESO',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildHeaderStat(
                Icons.timer,
                _formatearTiempo(_tiempoTranscurrido),
                'Tiempo',
              ),
              _buildHeaderStat(
                Icons.near_me,
                '${_distanciaRestante.toStringAsFixed(1)} km',
                'Distancia',
              ),
              _buildHeaderStat(
                Icons.access_time,
                '$_tiempoRestanteMin min',
                'ETA',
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
            target: _posicionConductor ??
                LatLng(widget.viaje.destinoLat, widget.viaje.destinoLng),
            zoom: 14,
          ),
          markers: _markers,
          polylines: _polylines,
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          zoomControlsEnabled: false,
          compassEnabled: true,
        ),
      ),
    );
  }

  Widget _buildBottomSheet() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Destination info
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.flag, color: Colors.red, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Destino',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.viaje.destinoLat.toStringAsFixed(4)}, ${widget.viaje.destinoLng.toStringAsFixed(4)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 👤 Información del pasajero
          if (widget.viaje.nombrePasajero != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  // Avatar del pasajero
                  widget.viaje.fotoPasajero != null && widget.viaje.fotoPasajero!.isNotEmpty
                      ? Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.blue, width: 2),
                            image: DecorationImage(
                              image: NetworkImage(widget.viaje.fotoPasajero!),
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
                            border: Border.all(color: Colors.blue, width: 2),
                          ),
                          child: const Icon(Icons.person, color: Colors.blue, size: 28),
                        ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tu pasajero',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                        Text(
                          widget.viaje.nombrePasajero ?? 'Pasajero',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Earnings display
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade50, Colors.green.shade100],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.attach_money, color: Colors.green, size: 28),
                const SizedBox(width: 8),
                const Text(
                  'Vas a ganar:',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'C\$ ${widget.viaje.costo.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 24,
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Finish trip button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _finalizando ? null : _finalizarViaje,
              icon: _finalizando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.check_circle, size: 24),
              label: Text(
                _finalizando ? 'Finalizando...' : 'Finalizar Viaje',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
              ),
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
}
