import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geocoding/geocoding.dart';

// IMPORTS NUEVOS
import 'package:go_router/go_router.dart';
import '../../../servicios/api_viajes.dart';
import '../../../proveedores/estado_viaje_proveedor.dart';
import '../../../modelos/viaje_model.dart';
import '../../../configuracion/app_config.dart';

class ResumenViajePantalla extends StatefulWidget {
  final double? origenLat;
  final double? origenLng;
  final double? destinoLat;
  final double? destinoLng;

  const ResumenViajePantalla({
    super.key,
    this.origenLat,
    this.origenLng,
    this.destinoLat,
    this.destinoLng,
  });

  @override
  State<ResumenViajePantalla> createState() => _ResumenViajePantallaState();
}

class _ResumenViajePantallaState extends State<ResumenViajePantalla> {
  final Completer<GoogleMapController> _mapController = Completer();
  final Set<Marker> _marcadores = {};
  final Set<Polyline> _rutas = {};
  final PolylinePoints _polylinePoints = PolylinePoints();

  //static const _apiKey = "AIzaSyDEJgMZLeYf381t_ud8o8o0aVI2U9VaMj4";
  final String _apiKey = AppConfig.googleMapsApiKey;
  LatLng? origen;
  LatLng? destino;
  String? direccionOrigen;
  String? direccionDestino;

  @override
  void initState() {
    super.initState();
    if (widget.origenLat != null && widget.destinoLat != null) {
      origen = LatLng(widget.origenLat!, widget.origenLng!);
      destino = LatLng(widget.destinoLat!, widget.destinoLng!);
      _cargarRuta();
      _cargarDirecciones();
    }
  }

  Future<void> _cargarRuta() async {
    if (origen == null || destino == null) return;

    setState(() {
      _marcadores
        ..add(
          Marker(
            markerId: const MarkerId('origen'),
            position: origen!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
          ),
        )
        ..add(
          Marker(
            markerId: const MarkerId('destino'),
            position: destino!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
          ),
        );
    });

    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json?origin=${origen!.latitude},${origen!.longitude}&destination=${destino!.latitude},${destino!.longitude}&mode=driving&key=$_apiKey',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      if (data['routes'] != null && data['routes'].isNotEmpty) {
        final puntos = data['routes'][0]['overview_polyline']['points'];
        final coords = _polylinePoints.decodePolyline(puntos);

        if (coords.isEmpty) {
          debugPrint("⚠️ No se recibieron puntos de ruta de la API.");
          return;
        }

        final polyline = Polyline(
          polylineId: const PolylineId('ruta'),
          color: Colors.redAccent,
          width: 5,
          points: coords.map((p) => LatLng(p.latitude, p.longitude)).toList(),
        );

        setState(() {
          _rutas.clear();
          _rutas.add(polyline);
        });

        final controller = await _mapController.future;

        double minLat = origen!.latitude;
        double maxLat = origen!.latitude;
        double minLng = origen!.longitude;
        double maxLng = origen!.longitude;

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

        await Future.delayed(const Duration(milliseconds: 800));

        await controller.animateCamera(
          CameraUpdate.newLatLngBounds(bounds, 80),
        );

        debugPrint("✅ Ruta cargada correctamente (${coords.length} puntos)");
      } else {
        debugPrint(
          "❌ Sin rutas encontradas entre los puntos. ${data['status']}",
        );
      }
    } else {
      debugPrint("❌ Error HTTP: ${response.statusCode}");
    }
  }

  Future<void> _cargarDirecciones() async {
    if (origen != null) {
      try {
        final l = await placemarkFromCoordinates(
          origen!.latitude,
          origen!.longitude,
        );
        if (l.isNotEmpty) {
          final p = l.first;
          final partes = [
            if ((p.street ?? '').isNotEmpty) p.street,
            if ((p.subLocality ?? '').isNotEmpty) p.subLocality,
            if ((p.locality ?? '').isNotEmpty) p.locality,
          ];
          final d = partes.join(', ');
          if (d.isNotEmpty) {
            setState(() => direccionOrigen = d);
          }
        }
      } catch (_) {}
    }
    if (destino != null) {
      try {
        final l = await placemarkFromCoordinates(
          destino!.latitude,
          destino!.longitude,
        );
        if (l.isNotEmpty) {
          final p = l.first;
          final partes = [
            if ((p.street ?? '').isNotEmpty) p.street,
            if ((p.subLocality ?? '').isNotEmpty) p.subLocality,
            if ((p.locality ?? '').isNotEmpty) p.locality,
          ];
          final d = partes.join(', ');
          if (d.isNotEmpty) {
            setState(() => direccionDestino = d);
          }
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    double distanciaKm = 0;
    if (widget.origenLat != null && widget.destinoLat != null) {
      final distancia = Geolocator.distanceBetween(
        widget.origenLat!,
        widget.origenLng!,
        widget.destinoLat!,
        widget.destinoLng!,
      );
      distanciaKm = distancia / 1000;
    }

    final tiempoMin = (distanciaKm / 25 * 60).clamp(1, 120).toStringAsFixed(0);

    // 💰 Nuevo cálculo de costo realista
    double costoBase = 30; // tarifa mínima
    double costoPorKm = 15; // tarifa variable
    double costoFinal = costoBase + (distanciaKm * costoPorKm);

    // Redondeo al múltiplo de 5 más cercano
    int costoRedondeado = (costoFinal / 5).round() * 5;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.redAccent,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Resumen del viaje',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            width: double.infinity,
            child: GoogleMap(
              onMapCreated: (controller) => _mapController.complete(controller),
              initialCameraPosition: CameraPosition(
                target: origen ?? const LatLng(12.136389, -86.251389),
                zoom: 14,
              ),
              markers: _marcadores,
              polylines: _rutas,
              zoomControlsEnabled: false,
              myLocationButtonEnabled: false,
              mapType: MapType.normal,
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
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(
                              Icons.location_on_rounded,
                              color: Colors.redAccent,
                              size: 22,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Detalles de tu recorrido',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 25, thickness: 1),
                        _infoRow(
                          'Origen',
                          direccionOrigen ??
                              '${widget.origenLat}, ${widget.origenLng}',
                          Colors.green,
                        ),
                        const SizedBox(height: 6),
                        _infoRow(
                          'Destino',
                          direccionDestino ??
                              '${widget.destinoLat}, ${widget.destinoLng}',
                          Colors.redAccent,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _dato(
                              'Distancia',
                              '${distanciaKm.toStringAsFixed(2)} km',
                            ),
                            _dato('Duración', '$tiempoMin min'),
                            _dato('Costo', 'C\$ $costoRedondeado'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: Consumer(
                      builder: (context, ref, _) {
                        final esperando = ref
                            .watch(estadoViajeProvider)
                            .esperando;
                        return ElevatedButton.icon(
                          onPressed: esperando
                              ? null
                              : () async {
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final navigator = Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  );

                                  if (widget.origenLat == null ||
                                      widget.destinoLat == null) {
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text('Coordenadas inválidas.'),
                                      ),
                                    );
                                    return;
                                  }

                                  showDialog(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (_) => const Center(
                                      child: CircularProgressIndicator(
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  );

                                  final viaje = Viaje(
                                    origenLat: widget.origenLat!,
                                    origenLng: widget.origenLng!,
                                    destinoLat: widget.destinoLat!,
                                    destinoLng: widget.destinoLng!,
                                    distanciaKm: distanciaKm,
                                    duracionMin: int.parse(tiempoMin),
                                    costo: costoRedondeado.toDouble(),
                                  );

                                  final resultado =
                                      await ApiViajes.solicitarViaje(viaje);

                                  if (!context.mounted) return;
                                  navigator.pop();

                                  if (resultado['exito']) {
                                    try {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '✅ ${resultado['mensaje']}',
                                          ),
                                        ),
                                      );
                                    } catch (e) {
                                      debugPrint(
                                        'Error showing success SnackBar: $e',
                                      );
                                    }
                                    ref
                                        .read(estadoViajeProvider.notifier)
                                        .iniciarEspera(
                                          idViaje: resultado['idViaje'] ?? 0,
                                          origenLat: widget.origenLat!,
                                          origenLng: widget.origenLng!,
                                          destinoLat: widget.destinoLat!,
                                          destinoLng: widget.destinoLng!,
                                          costo: costoRedondeado.toDouble(),
                                        );
                                    context.push(
                                      '/viaje_en_progreso',
                                      extra: {
                                        'idViaje': resultado['idViaje'] ?? 0,
                                        'origenLat': widget.origenLat!,
                                        'origenLng': widget.origenLng!,
                                        'destinoLat': widget.destinoLat!,
                                        'destinoLng': widget.destinoLng!,
                                        'costo': costoRedondeado.toDouble(),
                                      },
                                    );
                                  } else {
                                    try {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '❌ ${resultado['mensaje']}',
                                          ),
                                          backgroundColor: Colors.redAccent,
                                        ),
                                      );
                                    } catch (e) {
                                      debugPrint(
                                        'Error showing error SnackBar: $e',
                                      );
                                    }
                                  }
                                },
                          icon: const Icon(
                            Icons.local_taxi,
                            color: Colors.white,
                          ),
                          label: Text(
                            esperando
                                ? 'Esperando conductor…'
                                : 'Solicitar viaje',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: esperando
                                ? Colors.grey
                                : Colors.redAccent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 40,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 4,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dato(String titulo, String valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String titulo, String valor, Color color) {
    return Row(
      children: [
        Icon(Icons.circle, color: color, size: 12),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$titulo: $valor',
            style: const TextStyle(fontSize: 15, color: Colors.black87),
          ),
        ),
      ],
    );
  }
}
