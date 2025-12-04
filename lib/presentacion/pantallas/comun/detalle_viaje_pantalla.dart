import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../../../configuracion/app_config.dart';
import '../../../modelos/viaje_model.dart';

class DetalleViajePantalla extends StatefulWidget {
  final Viaje viaje;

  const DetalleViajePantalla({super.key, required this.viaje});

  @override
  State<DetalleViajePantalla> createState() => _DetalleViajePantallaState();
}

class _DetalleViajePantallaState extends State<DetalleViajePantalla> {
  final Completer<GoogleMapController> _mapController = Completer();
  final Set<Marker> _marcadores = {};
  final Set<Polyline> _rutas = {};
  final PolylinePoints _polylinePoints = PolylinePoints();
  final String _apiKey = AppConfig.googleMapsApiKey;

  @override
  void initState() {
    super.initState();
    _cargarMapa();
  }

  Future<void> _cargarMapa() async {
    final origen = LatLng(widget.viaje.origenLat, widget.viaje.origenLng);
    final destino = LatLng(widget.viaje.destinoLat, widget.viaje.destinoLng);

    // Marcadores
    setState(() {
      _marcadores
        ..add(
          Marker(
            markerId: const MarkerId('origen'),
            position: origen,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
            infoWindow: const InfoWindow(title: 'Origen'),
          ),
        )
        ..add(
          Marker(
            markerId: const MarkerId('destino'),
            position: destino,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
            infoWindow: const InfoWindow(title: 'Destino'),
          ),
        );
    });

    // Ruta
    await _trazarRuta(origen, destino);
  }

  Future<void> _trazarRuta(LatLng origen, LatLng destino) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json?origin=${origen.latitude},${origen.longitude}&destination=${destino.latitude},${destino.longitude}&mode=driving&key=$_apiKey',
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final puntos = data['routes'][0]['overview_polyline']['points'];
          final coords = _polylinePoints.decodePolyline(puntos);

          final polyline = Polyline(
            polylineId: const PolylineId('ruta_realizada'),
            color: Colors.blueAccent,
            width: 5,
            points: coords.map((p) => LatLng(p.latitude, p.longitude)).toList(),
          );

          setState(() {
            _rutas.add(polyline);
          });

          // Ajustar cámara
          final controller = await _mapController.future;
          _ajustarCamara(
            controller,
            coords.map((p) => LatLng(p.latitude, p.longitude)).toList(),
          );
        }
      }
    } catch (e) {
      debugPrint('Error al trazar ruta: $e');
    }
  }

  void _ajustarCamara(GoogleMapController controller, List<LatLng> puntos) {
    if (puntos.isEmpty) return;

    double minLat = puntos.first.latitude;
    double maxLat = puntos.first.latitude;
    double minLng = puntos.first.longitude;
    double maxLng = puntos.first.longitude;

    for (var p in puntos) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        50, // Padding
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del Viaje'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(widget.viaje.origenLat, widget.viaje.origenLng),
                zoom: 14,
              ),
              markers: _marcadores,
              polylines: _rutas,
              onMapCreated: (controller) => _mapController.complete(controller),
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
            ),
          ),
          _buildInfoPanel(),
        ],
      ),
    );
  }

  Widget _buildInfoPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Costo del viaje',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                Text(
                  'C\$ ${widget.viaje.costo.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  widget.viaje.fechaSolicitud != null
                      ? 'Fecha: ${DateFormat('dd/MM/yyyy HH:mm', 'es').format(widget.viaje.fechaSolicitud!)}'
                      : 'Fecha desconocida',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'Estado: ${widget.viaje.estado ?? "Desconocido"}',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            if (widget.viaje.nombreConductor != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.blueAccent,
                      child: Icon(Icons.person, size: 14, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Conductor',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          widget.viaje.nombreConductor!,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            if (widget.viaje.nombrePasajero != null)
              Row(
                children: [
                  const CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.orangeAccent,
                    child: Icon(Icons.person, size: 14, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pasajero',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        widget.viaje.nombrePasajero!,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
