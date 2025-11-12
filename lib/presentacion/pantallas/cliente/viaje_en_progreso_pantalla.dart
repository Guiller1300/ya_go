import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import '../../../configuracion/app_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../proveedores/estado_viaje_proveedor.dart';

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
  ConsumerState<ViajeEnProgresoPantalla> createState() => _ViajeEnProgresoPantallaState();
}

class _ViajeEnProgresoPantallaState extends ConsumerState<ViajeEnProgresoPantalla> {
  final Completer<GoogleMapController> _mapController = Completer();
  final Set<Marker> _marcadores = {};
  final Set<Polyline> _rutas = {};
  final PolylinePoints _polylinePoints = PolylinePoints();
  final String _apiKey = AppConfig.googleMapsApiKey;

  String _estado = 'Buscando conductor…';
  bool _bloquearMapa = true;

  @override
  void initState() {
    super.initState();
    _cargarRuta();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(estadoViajeProvider.notifier).ocultarOverlay();
    });
  }

  @override
  void dispose() {
    ref.read(estadoViajeProvider.notifier).mostrarOverlay();
    super.dispose();
  }

  Future<void> _cargarRuta() async {
    final origen = LatLng(widget.origenLat, widget.origenLng);
    final destino = LatLng(widget.destinoLat, widget.destinoLng);

    setState(() {
      _marcadores
        ..add(Marker(
          markerId: const MarkerId('origen'),
          position: origen,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ))
        ..add(Marker(
          markerId: const MarkerId('destino'),
          position: destino,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ));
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
        await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.redAccent),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Viaje en progreso', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            width: double.infinity,
            child: AbsorbPointer(
              absorbing: _bloquearMapa,
              child: GoogleMap(
                onMapCreated: (c) => _mapController.complete(c),
                initialCameraPosition: CameraPosition(target: LatLng(widget.origenLat, widget.origenLng), zoom: 14),
                markers: _marcadores,
                polylines: _rutas,
                zoomControlsEnabled: false,
                myLocationButtonEnabled: false,
                mapType: MapType.normal,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.local_taxi_rounded, color: Colors.redAccent, size: 22),
                            SizedBox(width: 8),
                            Text('Estado del viaje', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87)),
                          ],
                        ),
                        const Divider(height: 25, thickness: 1),
                        Row(
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 3, color: Colors.redAccent),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(_estado, style: const TextStyle(fontSize: 15, color: Colors.black87)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFFFFF2F4), borderRadius: BorderRadius.circular(20)),
                              child: Text('C\$ ${widget.costo.toStringAsFixed(0)}', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Consumer(builder: (context, ref, _) {
                          return ElevatedButton(
                            onPressed: () {
                              ref.read(estadoViajeProvider.notifier).finalizar();
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade300,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            child: const Text('Cancelar', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                          );
                        }),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.shield_rounded, color: Colors.white),
                          label: const Text('Seguridad', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}